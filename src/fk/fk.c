/*
 * libfk - identidade personalizada para o Termux (Headless Lab / A03Core).
 * libfk - custom identity for Termux (Headless Lab / A03Core).
 *
 * Carregada via LD_PRELOAD, troca SÓ os nomes mostrados (usuário, grupo e
 * hostname). Nada mais: uid/gid, home, shell e TODAS as informações do kernel
 * (release, version, machine) continuam reais — `uname -r` e o fastfetch
 * mostram o kernel verdadeiro do aparelho.
 * Loaded through LD_PRELOAD, it changes ONLY the displayed names (user, group,
 * hostname). uid/gid, home, shell and ALL kernel info stay real.
 *
 * Config (CHAVE=valor, '#' comenta): $FK_CONF, ou ~/.config/fk/fk.conf
 *   user=renato        nome do usuário do Termux (uid do app)
 *   group=renato       nome do grupo do Termux
 *   host=a03core       hostname exibido
 *   root_user=         nome exibido p/ uid 0 (vazio = "root" real)
 *   root_group=        idem para o gid 0
 *   uid.2000=shell2    nome exibido p/ um uid qualquer (e gid.N=)
 * Legado: ~/.custom_user e ~/.custom_host são lidos se não houver fk.conf.
 * FK_DISABLE=1 desliga a lib (vira no-op). Recarrega o arquivo sozinha.
 *
 * Compilar (no Termux):  clang -O2 -fPIC -shared -o libfk.so fk.c
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <grp.h>
#include <pthread.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/utsname.h>
#include <time.h>
#include <unistd.h>

#define NAMELEN 64
#define MAXMAP 16
#define FALLBACK_HOME "/data/data/com.termux/files/home"

struct ent { unsigned id; char name[NAMELEN]; };
struct cfg {
    char host[NAMELEN];
    struct ent u[MAXMAP]; int nu;
    struct ent g[MAXMAP]; int ng;
};

static struct cfg C;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static time_t last_check;
static struct timespec last_mtime;
static char cfg_path[512], leg_user[512], leg_host[512];
static int paths_ready;

static void trim(char *s) {
    size_t n = strlen(s);
    while (n && (s[n-1] == '\n' || s[n-1] == '\r' || s[n-1] == ' ' || s[n-1] == '\t')) s[--n] = 0;
    char *p = s; while (*p == ' ' || *p == '\t') p++;
    if (p != s) memmove(s, p, strlen(p) + 1);
}

/* nomes válidos: [A-Za-z0-9._-], sem espaços/':'/'/' (evita quebrar passwd/ssh) */
static int valid(const char *s) {
    if (!*s) return 0;
    for (; *s; s++)
        if (!((*s >= 'a' && *s <= 'z') || (*s >= 'A' && *s <= 'Z') || (*s >= '0' && *s <= '9') || *s == '.' || *s == '_' || *s == '-'))
            return 0;
    return 1;
}

static void put(struct ent *a, int *n, unsigned id, const char *name) {
    if (!valid(name) || strlen(name) >= NAMELEN) return;
    for (int i = 0; i < *n; i++) if (a[i].id == id) { strcpy(a[i].name, name); return; }
    if (*n < MAXMAP) { a[*n].id = id; strcpy(a[*n].name, name); (*n)++; }
}

static void init_paths(void) {
    if (paths_ready) return;
    const char *e = getenv("FK_CONF"), *h = getenv("HOME");
    if (!h || !*h) h = FALLBACK_HOME;
    if (e && *e) snprintf(cfg_path, sizeof cfg_path, "%s", e);
    else snprintf(cfg_path, sizeof cfg_path, "%s/.config/fk/fk.conf", h);
    snprintf(leg_user, sizeof leg_user, "%s/.custom_user", h);
    snprintf(leg_host, sizeof leg_host, "%s/.custom_host", h);
    paths_ready = 1;
}

static int read_line(const char *path, char *dst, size_t n) {
    FILE *f = fopen(path, "r"); if (!f) return 0;
    int ok = fgets(dst, (int)n, f) != NULL; fclose(f);
    if (ok) trim(dst);
    return ok && *dst;
}

static void load(struct cfg *c) {
    memset(c, 0, sizeof *c);
    FILE *f = fopen(cfg_path, "r");
    if (f) {
        char ln[256];
        while (fgets(ln, sizeof ln, f)) {
            trim(ln);
            if (!*ln || *ln == '#') continue;
            char *eq = strchr(ln, '='); if (!eq) continue;
            *eq = 0; char *k = ln, *v = eq + 1; trim(k); trim(v);
            uid_t me = getuid(); gid_t mg = getgid();
            if (!strcmp(k, "user") && me != 0) put(c->u, &c->nu, me, v);
            else if (!strcmp(k, "group") && mg != 0) put(c->g, &c->ng, mg, v);
            else if (!strcmp(k, "root_user")) put(c->u, &c->nu, 0, v);
            else if (!strcmp(k, "root_group")) put(c->g, &c->ng, 0, v);
            else if (!strcmp(k, "host") && valid(v) && strlen(v) < NAMELEN) strcpy(c->host, v);
            else if (!strncmp(k, "uid.", 4)) put(c->u, &c->nu, (unsigned)strtoul(k + 4, NULL, 10), v);
            else if (!strncmp(k, "gid.", 4)) put(c->g, &c->ng, (unsigned)strtoul(k + 4, NULL, 10), v);
        }
        fclose(f);
        return;
    }
    char b[NAMELEN];                       /* legado */
    if (read_line(leg_user, b, sizeof b)) { put(c->u, &c->nu, getuid(), b); put(c->g, &c->ng, getgid(), b); }
    if (read_line(leg_host, b, sizeof b) && valid(b)) snprintf(c->host, NAMELEN, "%s", b);
}

/* devolve cópia da config atual; recarrega se o arquivo mudou (checa 1x/s) */
static int snapshot(struct cfg *out) {
    const char *d = getenv("FK_DISABLE");
    if (d && *d && *d != '0') return 0;
    pthread_mutex_lock(&lock);
    init_paths();
    time_t now = time(NULL);
    if (now != last_check || !last_check) {
        last_check = now;
        struct stat st; struct timespec m = {0, 0};
        if (stat(cfg_path, &st) == 0 || stat(leg_user, &st) == 0) m = st.st_mtim;
        if (!last_mtime.tv_sec || m.tv_sec != last_mtime.tv_sec || m.tv_nsec != last_mtime.tv_nsec || !C.nu) {
            load(&C); last_mtime = m;
        }
    }
    *out = C;
    pthread_mutex_unlock(&lock);
    return 1;
}

static const char *lookup(const struct ent *a, int n, unsigned id) {
    for (int i = 0; i < n; i++) if (a[i].id == id) return a[i].name;
    return NULL;
}

static __thread char tl_u[NAMELEN], tl_g[NAMELEN];

static void fix_pw(struct passwd *p) {
    struct cfg c; if (!p || !snapshot(&c)) return;
    const char *n = lookup(c.u, c.nu, p->pw_uid);
    if (n) { strcpy(tl_u, n); p->pw_name = tl_u; }
}
static void fix_gr(struct group *g) {
    struct cfg c; if (!g || !snapshot(&c)) return;
    const char *n = lookup(c.g, c.ng, g->gr_gid);
    if (n) { strcpy(tl_g, n); g->gr_name = tl_g; }
}

#define REAL(ret, name, args) \
    static ret (*orig)args = NULL; \
    if (!orig) orig = (ret (*)args)dlsym(RTLD_NEXT, name)

/* nome customizado -> uid (para getpwnam("renato") achar o usuário real) */
static int name2id(const struct ent *a, int n, const char *name, unsigned *id) {
    for (int i = 0; i < n; i++) if (!strcmp(a[i].name, name)) { *id = a[i].id; return 1; }
    return 0;
}

struct passwd *getpwuid(uid_t uid) {
    REAL(struct passwd *, "getpwuid", (uid_t));
    struct passwd *p = orig(uid); fix_pw(p); return p;
}
struct passwd *getpwnam(const char *name) {
    REAL(struct passwd *, "getpwnam", (const char *));
    struct cfg c; unsigned id;
    if (snapshot(&c) && name2id(c.u, c.nu, name, &id)) return getpwuid((uid_t)id);
    struct passwd *p = orig(name); fix_pw(p); return p;
}
int getpwuid_r(uid_t uid, struct passwd *pw, char *buf, size_t len, struct passwd **res) {
    REAL(int, "getpwuid_r", (uid_t, struct passwd *, char *, size_t, struct passwd **));
    int r = orig(uid, pw, buf, len, res); if (!r && *res) fix_pw(pw); return r;
}
int getpwnam_r(const char *name, struct passwd *pw, char *buf, size_t len, struct passwd **res) {
    REAL(int, "getpwnam_r", (const char *, struct passwd *, char *, size_t, struct passwd **));
    struct cfg c; unsigned id;
    if (snapshot(&c) && name2id(c.u, c.nu, name, &id)) return getpwuid_r((uid_t)id, pw, buf, len, res);
    int r = orig(name, pw, buf, len, res); if (!r && *res) fix_pw(pw); return r;
}
struct group *getgrgid(gid_t gid) {
    REAL(struct group *, "getgrgid", (gid_t));
    struct group *g = orig(gid); fix_gr(g); return g;
}
struct group *getgrnam(const char *name) {
    REAL(struct group *, "getgrnam", (const char *));
    struct cfg c; unsigned id;
    if (snapshot(&c) && name2id(c.g, c.ng, name, &id)) return getgrgid((gid_t)id);
    struct group *g = orig(name); fix_gr(g); return g;
}
int getgrgid_r(gid_t gid, struct group *gr, char *buf, size_t len, struct group **res) {
    REAL(int, "getgrgid_r", (gid_t, struct group *, char *, size_t, struct group **));
    int r = orig(gid, gr, buf, len, res); if (!r && *res) fix_gr(gr); return r;
}
int getgrnam_r(const char *name, struct group *gr, char *buf, size_t len, struct group **res) {
    REAL(int, "getgrnam_r", (const char *, struct group *, char *, size_t, struct group **));
    struct cfg c; unsigned id;
    if (snapshot(&c) && name2id(c.g, c.ng, name, &id)) return getgrgid_r((gid_t)id, gr, buf, len, res);
    int r = orig(name, gr, buf, len, res); if (!r && *res) fix_gr(gr); return r;
}

char *getlogin(void) {
    REAL(char *, "getlogin", (void));
    struct cfg c; const char *n;
    if (snapshot(&c) && (n = lookup(c.u, c.nu, getuid()))) { strcpy(tl_u, n); return tl_u; }
    return orig();
}
int getlogin_r(char *buf, size_t len) {
    REAL(int, "getlogin_r", (char *, size_t));
    struct cfg c; const char *n;
    if (snapshot(&c) && (n = lookup(c.u, c.nu, getuid()))) {
        if (strlen(n) >= len) return ERANGE;
        strcpy(buf, n); return 0;
    }
    return orig(buf, len);
}

/* Só o nodename muda; release/version/machine ficam como o kernel devolve. */
int uname(struct utsname *u) {
    REAL(int, "uname", (struct utsname *));
    int r = orig(u); struct cfg c;
    if (!r && snapshot(&c) && *c.host) {
        strncpy(u->nodename, c.host, sizeof u->nodename - 1);
        u->nodename[sizeof u->nodename - 1] = 0;
    }
    return r;
}
int gethostname(char *name, size_t len) {
    REAL(int, "gethostname", (char *, size_t));
    struct cfg c;
    if (snapshot(&c) && *c.host) {
        if (strlen(c.host) >= len) { errno = ENAMETOOLONG; return -1; }
        strcpy(name, c.host); return 0;
    }
    return orig(name, len);
}

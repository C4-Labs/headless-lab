/*
 * libfk 2 - identidade personalizada para o Termux (Headless Lab).
 * libfk 2 - custom identity for Termux (Headless Lab).
 *
 * Carregada via LD_PRELOAD, troca SÓ os nomes mostrados (usuário, grupo e
 * hostname). Nada mais: uid/gid, home, shell e TODAS as informações do kernel
 * (release, version, machine) continuam reais: `uname -r` e o fastfetch mostram
 * o kernel verdadeiro do aparelho.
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
 *
 * Desligar:  FK_DISABLE=1 (só o processo/sessão), ou o arquivo "disabled" ao
 *            lado do fk.conf (vale para TODAS as sessões em ~1 s: `fk-ctl off`).
 * Switches:  FK_DISABLE=1 (this process tree) or a "disabled" file next to
 *            fk.conf (every session within ~1 s: `fk-ctl off`).
 *
 * ---------------------------------------------------------------------------
 * Por que a v2 / Why v2 (todas as versões do Android / every Android version)
 *   - Android < 9 (API < 28) não tem getpwnam_r, getpwuid_r, getgrnam_r,
 *     getgrgid_r nem getlogin_r na libc; a v1 chamava um ponteiro NULL
 *     (SIGSEGV) quando alguém usava essas funções. Agora cada função original
 *     é resolvida em tempo de execução e, se faltar, a v2 emula pela versão
 *     não-reentrante. Nunca chama endereço nulo.
 *   - Sem TLS (__thread): no Android < 10 o TLS em lib carregada por
 *     LD_PRELOAD usa emulação (pthread_key); os nomes ficam em um pool fixo.
 *   - Trava com tempo limite (nada de deadlock depois de fork) e sem I/O
 *     em processos que nunca perguntam um nome.
 *   - Se houver outra cópia da libfk no LD_PRELOAD (a v1, em ~/libfk.so), ela
 *     é pulada ao procurar a função original.
 *   Android < 9 (API < 28) lacks the *_r functions above; v1 called a NULL
 *   pointer. v2 resolves every original at run time, emulates the missing
 *   ones, uses no TLS, never blocks, and skips other libfk copies.
 *
 * Compilar / build:  bash src/fk/build.sh --install      (recomendado: testa antes de ligar)
 *                    clang -O2 -fPIC -shared -o libfk.so fk.c     (manual)
 *
 * Opções de compilação (opcionais): -DFK_FALLBACK_HOME="\"/caminho\"",
 *   -DFK_NO_POLYFILL (não emula as *_r ausentes), -DFK_TESTING (só testes).
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <grp.h>
#include <pthread.h>
#include <pwd.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/utsname.h>
#include <time.h>
#include <unistd.h>

/* Os cabecalhos do Termux/NDK (API < 26) trocam getpwuid/getpwnam/getpwuid_r por polyfills
 * "static" (#define getpwuid android_polyfill_getpwuid) e definem getgrent() inline: exportar
 * esses nomes direto da "redefinition of ...". Por isso cada funcao exportada tem um nome C
 * interno (fk_x_*) e o nome REAL do simbolo vem de __asm__("nome"): nao depende dos cabecalhos.
 * Termux/old-NDK headers turn getpwuid & co. into static polyfills; exporting them by C name
 * fails to compile, so every export has an internal C name plus an __asm__ symbol label. */
#define FK_VERSION "2.0.1"

#ifndef FK_FALLBACK_HOME
#define FK_FALLBACK_HOME "/data/data/com.termux/files/home"
#endif

#define FK_API __attribute__((visibility("default")))

#define NAMELEN 64
#define MAXMAP  16
#define POOLSZ  64
#define PATHLEN 512

/* ------------------------------------------------------------------------- *
 * Configuração em memória / in-memory config (tudo sob a trava `lk`)
 * ------------------------------------------------------------------------- */

struct ent { unsigned id; char name[NAMELEN]; };
struct cfg {
    char host[NAMELEN];
    char user[NAMELEN], group[NAMELEN];     /* nomes do uid/gid do PRÓPRIO processo */
    struct ent u[MAXMAP]; int nu;           /* root_user= e uid.N= */
    struct ent g[MAXMAP]; int ng;           /* root_group= e gid.N= */
};
struct fsig { long long a, b, c, d; };
#define NSIG_FILES 5                        /* fk.conf, alternativo, legado x2, flag "disabled" */

static struct cfg C;
static int have_cfg;
static int off_flag;
static time_t last_check;
static struct fsig last_sig[NSIG_FILES];
static char cfg_path[PATHLEN], alt_path[PATHLEN], leg_user[PATHLEN], leg_host[PATHLEN], off_path[PATHLEN + 16];
static char pool[POOLSZ][NAMELEN];          /* nomes devolvidos aos programas: nunca somem */
static int pool_n, pool_next;

static volatile int lk;                     /* trava da config, com tempo limite */
static volatile int plk;                    /* trava das consultas à libc que usam buffer único */
static int atfork_done;

static void fk_child_after_fork(void)
{
    __atomic_store_n(&lk, 0, __ATOMIC_RELEASE);
    __atomic_store_n(&plk, 0, __ATOMIC_RELEASE);
}

static int spin(volatile int *l)
{
    if (!__atomic_load_n(&atfork_done, __ATOMIC_ACQUIRE)) {      /* registra 1x, sem pagar nada antes do 1o uso */
        pthread_atfork(NULL, NULL, fk_child_after_fork);
        __atomic_store_n(&atfork_done, 1, __ATOMIC_RELEASE);
    }
    for (int i = 0; i < 2000; i++) {
        if (!__atomic_exchange_n(l, 1, __ATOMIC_ACQUIRE)) return 1;
        if (i > 8) sched_yield();
    }
    return 0;                                /* nunca trava o programa: sem a trava, vale o nome real */
}
static int lock_try(void) { return spin(&lk); }
static void unlock(void) { __atomic_store_n(&lk, 0, __ATOMIC_RELEASE); }
/* getpwuid()/getpwnam() devolvem um buffer único em algumas libcs (glibc): serializa as nossas consultas a ele */
static int plock(void) { return spin(&plk); }
static void punlock(int held) { if (held) __atomic_store_n(&plk, 0, __ATOMIC_RELEASE); }

/* ------------------------------------------------------------------------- *
 * Utilitários / helpers
 * ------------------------------------------------------------------------- */

static void trim(char *s)
{
    size_t n = strlen(s);
    while (n && (s[n - 1] == '\n' || s[n - 1] == '\r' || s[n - 1] == ' ' || s[n - 1] == '\t')) s[--n] = 0;
    char *p = s;
    while (*p == ' ' || *p == '\t') p++;
    if (p != s) memmove(s, p, strlen(p) + 1);
}

/* nomes válidos: [A-Za-z0-9._-], sem espaços, ':' ou '/'; não começa com '-' ou '.' */
static int valid(const char *s)
{
    if (!*s || *s == '-' || *s == '.') return 0;
    for (; *s; s++)
        if (!((*s >= 'a' && *s <= 'z') || (*s >= 'A' && *s <= 'Z') || (*s >= '0' && *s <= '9') ||
              *s == '.' || *s == '_' || *s == '-'))
            return 0;
    return 1;
}

static void setname(char *dst, const char *name)
{
    if (valid(name) && strlen(name) < NAMELEN) { strncpy(dst, name, NAMELEN - 1); dst[NAMELEN - 1] = 0; }
}

static void put(struct ent *a, int *n, unsigned id, const char *name)
{
    if (!valid(name) || strlen(name) >= NAMELEN) return;
    for (int i = 0; i < *n; i++)
        if (a[i].id == id) { strncpy(a[i].name, name, NAMELEN - 1); a[i].name[NAMELEN - 1] = 0; return; }
    if (*n < MAXMAP) { a[*n].id = id; strncpy(a[*n].name, name, NAMELEN - 1); a[*n].name[NAMELEN - 1] = 0; (*n)++; }
}

static int parse_id(const char *s, unsigned *out)
{
    char *end = NULL;
    if (!*s) return 0;
    errno = 0;
    unsigned long v = strtoul(s, &end, 10);
    if (errno || !end || *end || v > 0x7fffffffUL) return 0;
    *out = (unsigned)v;
    return 1;
}

static void fsig_of(const char *p, struct fsig *o)
{
    struct stat st;
    memset(o, 0, sizeof *o);
    if (p[0] && stat(p, &st) == 0) {
        o->a = (long long)st.st_mtim.tv_sec;
        o->b = (long long)st.st_mtim.tv_nsec;
        o->c = (long long)st.st_size;
        o->d = (long long)st.st_ino + 1;     /* +1: distingue "existe" de "não existe" */
    }
}

static void init_paths(void)
{
    const char *e = getenv("FK_CONF"), *h = getenv("HOME");
    char dir[PATHLEN];
    if (!h || !*h) h = FK_FALLBACK_HOME;
    alt_path[0] = 0;
    if (e && *e) {
        snprintf(cfg_path, sizeof cfg_path, "%s", e);
    } else {
        snprintf(cfg_path, sizeof cfg_path, "%s/.config/fk/fk.conf", h);
        if (strcmp(h, FK_FALLBACK_HOME))     /* shell root (su) costuma ter outro HOME */
            snprintf(alt_path, sizeof alt_path, "%s/.config/fk/fk.conf", FK_FALLBACK_HOME);
    }
    snprintf(leg_user, sizeof leg_user, "%s/.custom_user", h);
    snprintf(leg_host, sizeof leg_host, "%s/.custom_host", h);
    snprintf(dir, sizeof dir, "%s", cfg_path);
    char *slash = strrchr(dir, '/');
    if (slash) *slash = 0; else snprintf(dir, sizeof dir, ".");
    snprintf(off_path, sizeof off_path, "%s/disabled", dir);
}

static int read_line(const char *path, char *dst, size_t n)
{
    FILE *f = fopen(path, "r");
    if (!f) return 0;
    int ok = fgets(dst, (int)n, f) != NULL;
    fclose(f);
    if (ok) trim(dst);
    return ok && *dst;
}

static int load_file(struct cfg *c, const char *path)
{
    FILE *f = fopen(path, "r");
    if (!f) return 0;
    char ln[256];
    while (fgets(ln, sizeof ln, f)) {
        if (!strchr(ln, '\n') && !feof(f)) {            /* linha longa demais: descarta inteira */
            int ch;
            while ((ch = fgetc(f)) != '\n' && ch != EOF) { }
            continue;
        }
        trim(ln);
        if (!*ln || *ln == '#') continue;
        char *eq = strchr(ln, '=');
        if (!eq) continue;
        *eq = 0;
        char *k = ln, *v = eq + 1;
        trim(k); trim(v);
        unsigned id;
        if (!strcmp(k, "user")) setname(c->user, v);
        else if (!strcmp(k, "group")) setname(c->group, v);
        else if (!strcmp(k, "root_user")) put(c->u, &c->nu, 0, v);
        else if (!strcmp(k, "root_group")) put(c->g, &c->ng, 0, v);
        else if (!strcmp(k, "host")) setname(c->host, v);
        else if (!strncmp(k, "uid.", 4) && parse_id(k + 4, &id)) put(c->u, &c->nu, id, v);
        else if (!strncmp(k, "gid.", 4) && parse_id(k + 4, &id)) put(c->g, &c->ng, id, v);
    }
    fclose(f);
    return 1;
}

static void load(struct cfg *c)
{
    memset(c, 0, sizeof *c);
    if (load_file(c, cfg_path)) return;
    if (alt_path[0] && load_file(c, alt_path)) return;
    char b[NAMELEN];                                    /* legado */
    if (read_line(leg_user, b, sizeof b)) { setname(c->user, b); setname(c->group, b); }
    if (read_line(leg_host, b, sizeof b)) setname(c->host, b);
}

/* recarrega o arquivo se mudou (olha no máximo 1x por segundo). Chamar com a trava. */
static void refresh_locked(void)
{
    time_t now = time(NULL);
    if (have_cfg && now == last_check) return;
    last_check = now;
    init_paths();
    struct fsig s[NSIG_FILES];
    fsig_of(cfg_path, &s[0]); fsig_of(alt_path, &s[1]); fsig_of(leg_user, &s[2]); fsig_of(leg_host, &s[3]);
    fsig_of(off_path, &s[4]);
    off_flag = s[4].d != 0;
    if (!have_cfg || memcmp(s, last_sig, sizeof s)) {
        load(&C);
        memcpy(last_sig, s, sizeof s);
        have_cfg = 1;
    }
}

static int fk_disabled_env(void)
{
    const char *d = getenv("FK_DISABLE");
    return d && *d && *d != '0';
}

static char *intern(const char *s)                      /* com a trava */
{
    for (int i = 0; i < pool_n; i++)
        if (!strcmp(pool[i], s)) return pool[i];
    int i = pool_n < POOLSZ ? pool_n++ : (pool_next++ % POOLSZ);
    snprintf(pool[i], NAMELEN, "%s", s);
    return pool[i];
}

/* ------------------------------------------------------------------------- *
 * Consultas (cada uma: trava -> atualiza -> procura -> destrava)
 * ------------------------------------------------------------------------- */

static char *fk_user(uid_t id)
{
    const char *r = NULL;
    char *out = NULL;
    if (fk_disabled_env() || !lock_try()) return NULL;
    refresh_locked();
    if (!off_flag) {
        for (int i = 0; i < C.nu && !r; i++) if (C.u[i].id == (unsigned)id) r = C.u[i].name;
        if (!r && id != 0 && id == getuid() && C.user[0]) r = C.user;
        if (r) out = intern(r);
    }
    unlock();
    return out;
}

static char *fk_group(gid_t id)
{
    const char *r = NULL;
    char *out = NULL;
    if (fk_disabled_env() || !lock_try()) return NULL;
    refresh_locked();
    if (!off_flag) {
        for (int i = 0; i < C.ng && !r; i++) if (C.g[i].id == (unsigned)id) r = C.g[i].name;
        if (!r && id != 0 && id == getgid() && C.group[0]) r = C.group;
        if (r) out = intern(r);
    }
    unlock();
    return out;
}

static int fk_host(char *dst)                           /* dst: NAMELEN bytes */
{
    int ok = 0;
    if (fk_disabled_env() || !lock_try()) return 0;
    refresh_locked();
    if (!off_flag && C.host[0]) { snprintf(dst, NAMELEN, "%s", C.host); ok = 1; }
    unlock();
    return ok;
}

/* nome customizado -> id real (para getpwnam("renato") achar o usuário certo) */
static int fk_name2uid(const char *name, uid_t *out)
{
    int ok = 0;
    if (!name || fk_disabled_env() || !lock_try()) return 0;
    refresh_locked();
    if (!off_flag) {
        if (C.user[0] && getuid() != 0 && !strcmp(C.user, name)) { *out = getuid(); ok = 1; }   /* o próprio nome vence (root_user pode ter o mesmo nome) */
        for (int i = 0; i < C.nu && !ok; i++) if (!strcmp(C.u[i].name, name)) { *out = (uid_t)C.u[i].id; ok = 1; }
    }
    unlock();
    return ok;
}

static int fk_name2gid(const char *name, gid_t *out)
{
    int ok = 0;
    if (!name || fk_disabled_env() || !lock_try()) return 0;
    refresh_locked();
    if (!off_flag) {
        if (C.group[0] && getgid() != 0 && !strcmp(C.group, name)) { *out = getgid(); ok = 1; }
        for (int i = 0; i < C.ng && !ok; i++) if (!strcmp(C.g[i].name, name)) { *out = (gid_t)C.g[i].id; ok = 1; }
    }
    unlock();
    return ok;
}

static void fix_pw(struct passwd *p)
{
    if (!p) return;
    char *n = fk_user(p->pw_uid);
    if (n) p->pw_name = n;
}
static void fix_gr(struct group *g)
{
    if (!g) return;
    char *n = fk_group(g->gr_gid);
    if (n) g->gr_name = n;
}

/* ------------------------------------------------------------------------- *
 * Funções originais da libc, resolvidas em tempo de execução
 * ------------------------------------------------------------------------- */

#ifdef FK_TESTING
/* FK_HIDE=getpwuid_r,getlogin_r  finge que a libc não tem essas funções (simula Android < 9) */
static int hidden(const char *name)
{
    const char *h = getenv("FK_HIDE");
    size_t n = strlen(name);
    while (h && *h) {
        const char *e = strchr(h, ',');
        size_t l = e ? (size_t)(e - h) : strlen(h);
        if (l == n && !strncmp(h, name, n)) return 1;
        h = e ? e + 1 : NULL;
    }
    return 0;
}
#endif

static void *libc_handle(void)
{
    static void *h;
    static int tried;
    if (!__atomic_load_n(&tried, __ATOMIC_ACQUIRE)) {
#ifndef RTLD_NOLOAD
#define RTLD_NOLOAD 0
#endif
        static const char *const names[] = { "libc.so", "libc.so.6", "libc.so.7", NULL };
        for (int i = 0; names[i] && !h; i++) h = dlopen(names[i], RTLD_LAZY | RTLD_NOLOAD);
        __atomic_store_n(&tried, 1, __ATOMIC_RELEASE);
    }
    return h;
}

static int is_libfk(void *p)                           /* outra cópia da libfk (ex.: a v1 em ~/libfk.so) */
{
    Dl_info di;
    return p && dladdr(p, &di) && di.dli_fname && strstr(di.dli_fname, "libfk") != NULL;
}

static void *resolve(const char *name)
{
#ifdef FK_TESTING
    if (hidden(name)) return NULL;
#endif
    void *p = dlsym(RTLD_NEXT, name);
    if (p && is_libfk(p)) p = NULL;
    if (!p) {
        void *h = libc_handle();
        if (h) p = dlsym(h, name);
    }
    return p;
}

typedef struct passwd *(*pw_uid_f)(uid_t);
typedef struct passwd *(*pw_nam_f)(const char *);
typedef int (*pw_uid_r_f)(uid_t, struct passwd *, char *, size_t, struct passwd **);
typedef int (*pw_nam_r_f)(const char *, struct passwd *, char *, size_t, struct passwd **);
typedef struct group *(*gr_gid_f)(gid_t);
typedef struct group *(*gr_nam_f)(const char *);
typedef int (*gr_gid_r_f)(gid_t, struct group *, char *, size_t, struct group **);
typedef int (*gr_nam_r_f)(const char *, struct group *, char *, size_t, struct group **);
typedef struct passwd *(*pw_ent_f)(void);
typedef struct group *(*gr_ent_f)(void);
typedef char *(*login_f)(void);
typedef int (*login_r_f)(char *, size_t);
typedef int (*uname_f)(struct utsname *);
typedef int (*hostname_f)(char *, size_t);

#define REAL(T, name)                                                      \
    static T real_##name(void)                                             \
    {                                                                      \
        static T fn;                                                       \
        static int done;                                                   \
        if (!__atomic_load_n(&done, __ATOMIC_ACQUIRE)) {                   \
            fn = (T)resolve(#name);                                        \
            __atomic_store_n(&done, 1, __ATOMIC_RELEASE);                  \
        }                                                                  \
        return fn;                                                         \
    }

REAL(pw_uid_f, getpwuid)
REAL(pw_nam_f, getpwnam)
REAL(pw_uid_r_f, getpwuid_r)
REAL(pw_nam_r_f, getpwnam_r)
REAL(gr_gid_f, getgrgid)
REAL(gr_nam_f, getgrnam)
REAL(gr_gid_r_f, getgrgid_r)
REAL(gr_nam_r_f, getgrnam_r)
REAL(pw_ent_f, getpwent)
REAL(gr_ent_f, getgrent)
REAL(login_f, getlogin)
REAL(login_r_f, getlogin_r)
REAL(uname_f, uname)
REAL(hostname_f, gethostname)

/* ------------------------------------------------------------------------- *
 * Emulação das funções *_r que faltam na libc (Android < 9)
 * ------------------------------------------------------------------------- */

#ifndef FK_NO_POLYFILL
static int copy_pw_r(const struct passwd *src, struct passwd *pw, char *buf, size_t len, struct passwd **res)
{
    const char *f[4] = { src->pw_name, src->pw_passwd, src->pw_dir, src->pw_shell };
    size_t need = 0;
    for (int k = 0; k < 4; k++) if (f[k]) need += strlen(f[k]) + 1;
    if (need > len) { *res = NULL; return ERANGE; }
    *pw = *src;                  /* o gecos (se existir nesta ABI) continua apontando para a libc */
    char *p = buf, *out[4];
    for (int k = 0; k < 4; k++) {
        if (!f[k]) { out[k] = NULL; continue; }
        size_t n = strlen(f[k]) + 1;
        memcpy(p, f[k], n); out[k] = p; p += n;
    }
    pw->pw_name = out[0]; pw->pw_passwd = out[1]; pw->pw_dir = out[2]; pw->pw_shell = out[3];
    *res = pw;
    return 0;
}

static int copy_gr_r(const struct group *src, struct group *gr, char *buf, size_t len, struct group **res)
{
    size_t nmem = 0, need = strlen(src->gr_name) + 1;
    if (src->gr_passwd) need += strlen(src->gr_passwd) + 1;
    if (src->gr_mem) for (; src->gr_mem[nmem]; nmem++) need += strlen(src->gr_mem[nmem]) + 1;
    size_t ptrs = (nmem + 1) * sizeof(char *);
    need += ptrs + sizeof(char *);                      /* folga para alinhar o vetor */
    if (need > len) { *res = NULL; return ERANGE; }
    uintptr_t a = ((uintptr_t)buf + (sizeof(char *) - 1)) & ~(uintptr_t)(sizeof(char *) - 1);
    char **mem = (char **)a;
    char *p = (char *)a + ptrs;
    *gr = *src;
    size_t n = strlen(src->gr_name) + 1;
    memcpy(p, src->gr_name, n); gr->gr_name = p; p += n;
    if (src->gr_passwd) { n = strlen(src->gr_passwd) + 1; memcpy(p, src->gr_passwd, n); gr->gr_passwd = p; p += n; }
    for (size_t i = 0; i < nmem; i++) { n = strlen(src->gr_mem[i]) + 1; memcpy(p, src->gr_mem[i], n); mem[i] = p; p += n; }
    mem[nmem] = NULL;
    gr->gr_mem = mem;
    *res = gr;
    return 0;
}
#endif

/* ------------------------------------------------------------------------- *
 * Núcleo das consultas por id (usado pelas versões por nome e por id)
 * ------------------------------------------------------------------------- */

static struct passwd *do_getpwuid(uid_t uid)
{
    pw_uid_f f = real_getpwuid();
    if (!f) { errno = ENOSYS; return NULL; }
    int h = plock();
    struct passwd *p = f(uid);
    fix_pw(p);
    punlock(h);
    return p;
}

static int do_getpwuid_r(uid_t uid, struct passwd *pw, char *buf, size_t len, struct passwd **res)
{
    pw_uid_r_f f = real_getpwuid_r();
    int r;
    if (f) {
        r = f(uid, pw, buf, len, res);
    } else {
#ifndef FK_NO_POLYFILL
        pw_uid_f g = real_getpwuid();
        if (!g) return ENOSYS;
        int h = plock();
        errno = 0;
        struct passwd *p = g(uid);
        if (!p) { int e = errno; punlock(h); *res = NULL; return e; }
        r = copy_pw_r(p, pw, buf, len, res);
        punlock(h);
#else
        *res = NULL;
        return ENOSYS;
#endif
    }
    if (r == 0 && *res) fix_pw(pw);
    return r;
}

static struct group *do_getgrgid(gid_t gid)
{
    gr_gid_f f = real_getgrgid();
    if (!f) { errno = ENOSYS; return NULL; }
    int h = plock();
    struct group *g = f(gid);
    fix_gr(g);
    punlock(h);
    return g;
}

static int do_getgrgid_r(gid_t gid, struct group *gr, char *buf, size_t len, struct group **res)
{
    gr_gid_r_f f = real_getgrgid_r();
    int r;
    if (f) {
        r = f(gid, gr, buf, len, res);
    } else {
#ifndef FK_NO_POLYFILL
        gr_gid_f g = real_getgrgid();
        if (!g) return ENOSYS;
        int h = plock();
        errno = 0;
        struct group *p = g(gid);
        if (!p) { int e = errno; punlock(h); *res = NULL; return e; }
        r = copy_gr_r(p, gr, buf, len, res);
        punlock(h);
#else
        *res = NULL;
        return ENOSYS;
#endif
    }
    if (r == 0 && *res) fix_gr(gr);
    return r;
}

/* ------------------------------------------------------------------------- *
 * Funções exportadas / exported wrappers
 * ------------------------------------------------------------------------- */

FK_API const char *fk_version(void);
FK_API const char *fk_version(void) { return FK_VERSION; }

FK_API struct passwd *fk_x_getpwuid(uid_t uid) __asm__("getpwuid");
FK_API struct passwd *fk_x_getpwuid(uid_t uid) { return do_getpwuid(uid); }

FK_API struct passwd *fk_x_getpwnam(const char *name) __asm__("getpwnam");
FK_API struct passwd *fk_x_getpwnam(const char *name)
{
    uid_t id;
    if (fk_name2uid(name, &id)) return do_getpwuid(id);
    pw_nam_f f = real_getpwnam();
    if (!f) { errno = ENOSYS; return NULL; }
    int h = plock();
    struct passwd *p = f(name);
    fix_pw(p);
    punlock(h);
    return p;
}

FK_API int fk_x_getpwuid_r(uid_t uid, struct passwd *pw, char *buf, size_t len, struct passwd **res) __asm__("getpwuid_r");
FK_API int fk_x_getpwuid_r(uid_t uid, struct passwd *pw, char *buf, size_t len, struct passwd **res)
{
    return do_getpwuid_r(uid, pw, buf, len, res);
}

FK_API int fk_x_getpwnam_r(const char *name, struct passwd *pw, char *buf, size_t len, struct passwd **res) __asm__("getpwnam_r");
FK_API int fk_x_getpwnam_r(const char *name, struct passwd *pw, char *buf, size_t len, struct passwd **res)
{
    uid_t id;
    if (fk_name2uid(name, &id)) return do_getpwuid_r(id, pw, buf, len, res);
    pw_nam_r_f f = real_getpwnam_r();
    if (f) {
        int r = f(name, pw, buf, len, res);
        if (r == 0 && *res) fix_pw(pw);
        return r;
    }
#ifndef FK_NO_POLYFILL
    pw_nam_f g = real_getpwnam();
    if (!g) return ENOSYS;
    int h = plock();
    errno = 0;
    struct passwd *p = g(name);
    if (!p) { int e = errno; punlock(h); *res = NULL; return e; }
    int r = copy_pw_r(p, pw, buf, len, res);
    punlock(h);
    if (r == 0 && *res) fix_pw(pw);
    return r;
#else
    *res = NULL;
    return ENOSYS;
#endif
}

FK_API struct group *fk_x_getgrgid(gid_t gid) __asm__("getgrgid");
FK_API struct group *fk_x_getgrgid(gid_t gid) { return do_getgrgid(gid); }

FK_API struct group *fk_x_getgrnam(const char *name) __asm__("getgrnam");
FK_API struct group *fk_x_getgrnam(const char *name)
{
    gid_t id;
    if (fk_name2gid(name, &id)) return do_getgrgid(id);
    gr_nam_f f = real_getgrnam();
    if (!f) { errno = ENOSYS; return NULL; }
    int h = plock();
    struct group *g = f(name);
    fix_gr(g);
    punlock(h);
    return g;
}

FK_API int fk_x_getgrgid_r(gid_t gid, struct group *gr, char *buf, size_t len, struct group **res) __asm__("getgrgid_r");
FK_API int fk_x_getgrgid_r(gid_t gid, struct group *gr, char *buf, size_t len, struct group **res)
{
    return do_getgrgid_r(gid, gr, buf, len, res);
}

FK_API int fk_x_getgrnam_r(const char *name, struct group *gr, char *buf, size_t len, struct group **res) __asm__("getgrnam_r");
FK_API int fk_x_getgrnam_r(const char *name, struct group *gr, char *buf, size_t len, struct group **res)
{
    gid_t id;
    if (fk_name2gid(name, &id)) return do_getgrgid_r(id, gr, buf, len, res);
    gr_nam_r_f f = real_getgrnam_r();
    if (f) {
        int r = f(name, gr, buf, len, res);
        if (r == 0 && *res) fix_gr(gr);
        return r;
    }
#ifndef FK_NO_POLYFILL
    gr_nam_f g = real_getgrnam();
    if (!g) return ENOSYS;
    int h = plock();
    errno = 0;
    struct group *p = g(name);
    if (!p) { int e = errno; punlock(h); *res = NULL; return e; }
    int r = copy_gr_r(p, gr, buf, len, res);
    punlock(h);
    if (r == 0 && *res) fix_gr(gr);
    return r;
#else
    *res = NULL;
    return ENOSYS;
#endif
}

/* enumeração (getent passwd, compgen -u...): só corrige o nome de cada entrada */
FK_API struct passwd *fk_x_getpwent(void) __asm__("getpwent");
FK_API struct passwd *fk_x_getpwent(void)
{
    pw_ent_f f = real_getpwent();
    if (!f) return NULL;
    struct passwd *p = f();
    fix_pw(p);
    return p;
}

FK_API struct group *fk_x_getgrent(void) __asm__("getgrent");
FK_API struct group *fk_x_getgrent(void)
{
    gr_ent_f f = real_getgrent();
    if (!f) return NULL;
    struct group *g = f();
    fix_gr(g);
    return g;
}

FK_API char *fk_x_getlogin(void) __asm__("getlogin");
FK_API char *fk_x_getlogin(void)
{
    char *n = fk_user(getuid());
    if (n) return n;
    login_f f = real_getlogin();
    return f ? f() : NULL;
}

FK_API int fk_x_getlogin_r(char *buf, size_t len) __asm__("getlogin_r");
FK_API int fk_x_getlogin_r(char *buf, size_t len)
{
    const char *n = fk_user(getuid());
    if (n) {
        if (strlen(n) >= len) return ERANGE;
        strcpy(buf, n);
        return 0;
    }
    login_r_f f = real_getlogin_r();
    if (f) return f(buf, len);
#ifndef FK_NO_POLYFILL
    login_f g = real_getlogin();                        /* Android < 9 não tem getlogin_r */
    const char *r = g ? g() : NULL;
    if (!r) return ENXIO;
    if (strlen(r) >= len) return ERANGE;
    strcpy(buf, r);
    return 0;
#else
    return ENOSYS;
#endif
}

/* Só o nodename muda; release/version/machine ficam como o kernel devolve. */
FK_API int fk_x_uname(struct utsname *u) __asm__("uname");
FK_API int fk_x_uname(struct utsname *u)
{
    uname_f f = real_uname();
    if (!f) { errno = ENOSYS; return -1; }
    int r = f(u);
    char h[NAMELEN];
    if (r == 0 && fk_host(h)) {
        strncpy(u->nodename, h, sizeof u->nodename - 1);
        u->nodename[sizeof u->nodename - 1] = 0;
    }
    return r;
}

FK_API int fk_x_gethostname(char *name, size_t len) __asm__("gethostname");
FK_API int fk_x_gethostname(char *name, size_t len)
{
    char h[NAMELEN];
    if (fk_host(h)) {
        if (strlen(h) >= len) { errno = ENAMETOOLONG; return -1; }
        strcpy(name, h);
        return 0;
    }
    hostname_f f = real_gethostname();
    if (f) return f(name, len);
    struct utsname u;                                   /* último recurso */
    uname_f g = real_uname();
    if (!g || g(&u) != 0) { errno = ENOSYS; return -1; }
    if (strlen(u.nodename) >= len) { errno = ENAMETOOLONG; return -1; }
    strcpy(name, u.nodename);
    return 0;
}

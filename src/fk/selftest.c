/*
 * fk_selftest - autoteste da libfk (usado por build.sh e por `fk-ctl doctor`).
 * fk_selftest - self-test for libfk (used by build.sh and `fk-ctl doctor`).
 *
 * Não depende de nenhuma função "nova" da libc: tudo é procurado com dlsym, então
 * roda no Android 5+ até o mais recente.
 * Uses no "new" libc function directly: everything goes through dlsym, so it runs
 * from Android 5 to the latest.
 *
 *   fk_selftest --libc                          lista o que a libc DESTE aparelho tem (rode SEM a lib)
 *   fk_selftest [--quiet] [--fast] --check USUARIO GRUPO HOST
 *                                               confere a lib carregada (LD_PRELOAD) com FK_CONF de teste
 *                                               (--fast pula as esperas de recarga do fk.conf e da chave "disabled")
 *
 * Saída: linhas "ok NOME" / "FAIL NOME: motivo" / "info ..." e, no fim,
 *        "RESULT pass" ou "RESULT fail". Código de saída 0 = passou.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <grp.h>
#include <pthread.h>
#include <pwd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

/* Cabecalhos do Termux/NDK antigo trocam getpwuid & co. por polyfills static: aqui queremos o
 * simbolo REAL (o que a libfk intercepta), entao declaramos com nome interno + __asm__. */
#undef getpwuid
#undef getpwnam
#undef getpwuid_r
#undef getpwnam_r
struct passwd *sx_getpwuid(uid_t) __asm__("getpwuid");
struct passwd *sx_getpwnam(const char *) __asm__("getpwnam");
struct group *sx_getgrgid(gid_t) __asm__("getgrgid");
struct group *sx_getgrnam(const char *) __asm__("getgrnam");


static int total, fails, quiet, fast;
static const char *EU, *EG, *EH;       /* usuário, grupo e host esperados */

static void ok(const char *name) { total++; if (!quiet) printf("ok   %s\n", name); }
static void bad(const char *name, const char *why) { total++; fails++; printf("FAIL %s: %s\n", name, why); }
#define CHECK(name, cond, why) do { if (cond) ok(name); else bad(name, why); } while (0)

static void *sym(const char *n) { return dlsym(RTLD_DEFAULT, n); }

static void *libc_h(void)
{
    static void *h;
    static const char *const names[] = { "libc.so", "libc.so.6", "libc.so.7", NULL };
#ifndef RTLD_NOLOAD
#define RTLD_NOLOAD 0
#endif
    for (int i = 0; names[i] && !h; i++) h = dlopen(names[i], RTLD_LAZY | RTLD_NOLOAD);
    return h;
}
static void *native(const char *n) { void *h = libc_h(); return h ? dlsym(h, n) : NULL; }

static const char *const FUNCS[] = {
    "getpwuid", "getpwnam", "getpwuid_r", "getpwnam_r", "getgrgid", "getgrnam", "getgrgid_r", "getgrnam_r",
    "getpwent", "getgrent", "getlogin", "getlogin_r", "uname", "gethostname", NULL
};

static int do_libc(void)
{
    for (int i = 0; FUNCS[i]; i++) printf("libc.%s=%d\n", FUNCS[i], sym(FUNCS[i]) != NULL);
    return 0;
}

/* ---------------------------------------------------------------- threads */
static void *worker(void *arg)
{
    int *errs = arg;
    char buf[1024], h[128];
    /* so funcoes reentrantes: sx_getpwuid() devolve um buffer unico da libc (glibc) e duas threads brigariam por ele */
    int (*gpr)(uid_t, struct passwd *, char *, size_t, struct passwd **) = sym("getpwuid_r");
    for (int i = 0; i < 300; i++) {
        struct passwd pw, *res = NULL;
        if (gpr && (gpr(getuid(), &pw, buf, sizeof buf, &res) != 0 || !res || strcmp(pw.pw_name, EU))) (*errs)++;
        if (gethostname(h, sizeof h) != 0 || strcmp(h, EH)) (*errs)++;
        char *lg = getlogin();
        if (!lg || strcmp(lg, EU)) (*errs)++;
    }
    return NULL;
}

static int host_is(const char *want)
{
    char h[128];
    return gethostname(h, sizeof h) == 0 && !strcmp(h, want);
}

/* espera até ~3 s a lib perceber a mudança (ela confere o arquivo 1x por segundo) */
static int wait_host(const char *want)
{
    for (int i = 0; i < 30; i++) {
        if (host_is(want)) return 1;
        struct timespec ts = { 0, 100 * 1000 * 1000 };
        nanosleep(&ts, NULL);
    }
    return 0;
}

static int write_file(const char *path, const char *txt)
{
    FILE *f = fopen(path, "w");
    if (!f) return 0;
    fputs(txt, f);
    return fclose(f) == 0;
}

static int do_check(const char *path_conf)
{
    char why[256], buf[2048];
    const char *(*ver)(void) = sym("fk_version");
    if (!ver) {
        bad("lib carregada", "fk_version nao encontrado: a lib nao entrou no LD_PRELOAD (ELF errado? caminho?)");
        printf("RESULT fail\n");
        return 1;
    }
    printf("info version=%s\n", ver());
    ok("lib carregada");
    for (int i = 0; FUNCS[i]; i++) printf("info native.%s=%d\n", FUNCS[i], native(FUNCS[i]) != NULL);

    typedef struct passwd *(*pw_uid_f)(uid_t);
    typedef struct group *(*gr_gid_f)(gid_t);
    pw_uid_f real_pwuid = (pw_uid_f)native("getpwuid");
    gr_gid_f real_grgid = (gr_gid_f)native("getgrgid");

    /* ---- passwd */
    struct passwd *p = sx_getpwuid(getuid());
    CHECK("getpwuid: nome", p && !strcmp(p->pw_name, EU), "nome nao e o configurado");
    CHECK("getpwuid: uid/gid reais", p && p->pw_uid == getuid() && p->pw_gid == getgid(), "uid/gid mudaram");
    if (p && real_pwuid) {
        /* copia antes: a consulta direta pode reaproveitar o mesmo buffer interno da libc */
        char home_a[512], home_b[512], sh_a[256], sh_b[256];
        snprintf(home_a, sizeof home_a, "%s", p->pw_dir ? p->pw_dir : "");
        snprintf(sh_a, sizeof sh_a, "%s", p->pw_shell ? p->pw_shell : "");
        struct passwd *r0 = real_pwuid(getuid());
        snprintf(home_b, sizeof home_b, "%s", r0 && r0->pw_dir ? r0->pw_dir : "");
        snprintf(sh_b, sizeof sh_b, "%s", r0 && r0->pw_shell ? r0->pw_shell : "");
        CHECK("getpwuid: home e shell reais", !strcmp(home_a, home_b) && !strcmp(sh_a, sh_b), "home/shell mudaram");
    }
    struct passwd *pn = sx_getpwnam(EU);
    CHECK("getpwnam(nome customizado)", pn && pn->pw_uid == getuid(), "nao achou o uid real");

    int (*gpr)(uid_t, struct passwd *, char *, size_t, struct passwd **) = sym("getpwuid_r");
    int (*gnr)(const char *, struct passwd *, char *, size_t, struct passwd **) = sym("getpwnam_r");
    if (gpr) {
        struct passwd pw, *res = NULL;
        int r = gpr(getuid(), &pw, buf, sizeof buf, &res);
        CHECK("getpwuid_r: nome", r == 0 && res && !strcmp(pw.pw_name, EU), "nome nao e o configurado");
        CHECK("getpwuid_r: home preenchido", r == 0 && res && pw.pw_dir && *pw.pw_dir, "home vazio");
        res = (struct passwd *)1;
        r = gpr(getuid(), &pw, buf, 4, &res);
        if (!(r != 0 && res == NULL)) printf("info getpwuid_r(buffer pequeno) devolveu %d (esperado erro, res NULL)\n", r);
        res = NULL;
        r = gpr(4242424, &pw, buf, sizeof buf, &res);
        CHECK("getpwuid_r: uid inexistente", r == 0 ? res == NULL : 1, "res deveria ser NULL");
    } else {
        printf("info getpwuid_r ausente\n");
    }
    if (gnr) {
        struct passwd pw, *res = NULL;
        int r = gnr(EU, &pw, buf, sizeof buf, &res);
        CHECK("getpwnam_r(nome customizado)", r == 0 && res && pw.pw_uid == getuid(), "nao achou o uid real");
    }

    /* ---- group */
    struct group *g = sx_getgrgid(getgid());
    CHECK("getgrgid: nome", g && !strcmp(g->gr_name, EG), "nome nao e o configurado");
    CHECK("getgrgid: gid real", g && g->gr_gid == getgid(), "gid mudou");
    struct group *gn = sx_getgrnam(EG);
    CHECK("getgrnam(nome customizado)", gn && gn->gr_gid == getgid(), "nao achou o gid real");
    (void)real_grgid;
    int (*ggr)(gid_t, struct group *, char *, size_t, struct group **) = sym("getgrgid_r");
    int (*gnmr)(const char *, struct group *, char *, size_t, struct group **) = sym("getgrnam_r");
    if (ggr) {
        struct group gr, *res = NULL;
        int r = ggr(getgid(), &gr, buf, sizeof buf, &res);
        CHECK("getgrgid_r: nome", r == 0 && res && !strcmp(gr.gr_name, EG), "nome nao e o configurado");
        int okmem = 1;
        if (r == 0 && res && gr.gr_mem) {
            int n = 0;
            while (gr.gr_mem[n] && n < 64) n++;
            okmem = n < 64;
        }
        CHECK("getgrgid_r: gr_mem valido", okmem, "gr_mem sem terminador");
    } else {
        printf("info getgrgid_r ausente\n");
    }
    if (gnmr) {
        struct group gr, *res = NULL;
        int r = gnmr(EG, &gr, buf, sizeof buf, &res);
        CHECK("getgrnam_r(nome customizado)", r == 0 && res && gr.gr_gid == getgid(), "nao achou o gid real");
    }

    /* ---- login */
    char *lg = getlogin();
    CHECK("getlogin", lg && !strcmp(lg, EU), "nome nao e o configurado");
    int (*glr)(char *, size_t) = sym("getlogin_r");
    if (glr) {
        char lb[128];
        int r = glr(lb, sizeof lb);
        CHECK("getlogin_r", r == 0 && !strcmp(lb, EU), "nome nao e o configurado");
        CHECK("getlogin_r: buffer pequeno", glr(lb, 1) == ERANGE, "deveria devolver ERANGE");
    } else {
        printf("info getlogin_r ausente\n");
    }

    /* ---- host e kernel */
    char h[128];
    CHECK("gethostname", gethostname(h, sizeof h) == 0 && !strcmp(h, EH), "host nao e o configurado");
    CHECK("gethostname: buffer pequeno", gethostname(h, 1) == -1 && errno == ENAMETOOLONG, "deveria falhar com ENAMETOOLONG");
    struct utsname u, k;
    int ru = uname(&u);
    int rk = (int)syscall(SYS_uname, &k);                /* direto no kernel, sem passar pela lib */
    CHECK("uname: nodename", ru == 0 && !strcmp(u.nodename, EH), "host nao e o configurado");
    snprintf(why, sizeof why, "kernel mudou: %s vs %s", u.release, k.release);
    CHECK("uname: kernel continua real", ru == 0 && rk == 0 && !strcmp(u.release, k.release) &&
          !strcmp(u.version, k.version) && !strcmp(u.machine, k.machine) && !strcmp(u.sysname, k.sysname), why);

    /* ---- root nao muda sem root_user= */
    struct passwd *p0 = sx_getpwuid(0);
    CHECK("getpwuid(0) existe", p0 != NULL, "uid 0 sumiu");

    /* ---- threads */
    {
        pthread_t th[4];
        int errs[4] = { 0, 0, 0, 0 }, started = 0;
        for (int i = 0; i < 4; i++) if (pthread_create(&th[i], NULL, worker, &errs[i]) == 0) started++; else break;
        int bad_n = 0;
        for (int i = 0; i < started; i++) { pthread_join(th[i], NULL); bad_n += errs[i]; }
        snprintf(why, sizeof why, "%d respostas erradas em %d threads", bad_n, started);
        CHECK("threads (4 x 300 consultas)", started > 0 && bad_n == 0, why);
    }

    /* ---- fork (sem deadlock) */
    {
        pid_t pid = fork();
        if (pid == 0) {
            struct passwd *c = sx_getpwuid(getuid());
            char hh[128];
            int good = c && !strcmp(c->pw_name, EU) && gethostname(hh, sizeof hh) == 0 && !strcmp(hh, EH);
            _exit(good ? 0 : 3);
        }
        int st = -1;
        CHECK("fork: filho consulta nomes", pid > 0 && waitpid(pid, &st, 0) == pid && WIFEXITED(st) && WEXITSTATUS(st) == 0,
              "o processo filho falhou ou travou");
    }

    /* ---- FK_DISABLE em tempo de execucao */
    setenv("FK_DISABLE", "1", 1);
    char real_h[128];
    int got = gethostname(real_h, sizeof real_h) == 0;
    CHECK("FK_DISABLE=1 devolve o nome real", got && strcmp(real_h, EH) != 0, "continuou mostrando o nome customizado");
    unsetenv("FK_DISABLE");

    /* ---- recarga do fk.conf e chave "disabled" (~1 s) */
    if (!fast && path_conf && *path_conf) {
        char dir[512], flag[560], orig[2048] = "", line[2048];
        snprintf(dir, sizeof dir, "%s", path_conf);
        char *sl = strrchr(dir, '/');
        if (sl) *sl = 0; else snprintf(dir, sizeof dir, ".");
        snprintf(flag, sizeof flag, "%s/disabled", dir);
        FILE *f = fopen(path_conf, "r");
        if (f) { size_t n = fread(orig, 1, sizeof orig - 1, f); orig[n] = 0; fclose(f); }
        snprintf(line, sizeof line, "user=%s\ngroup=%s\nhost=fkreload\n", EU, EG);
        if (write_file(path_conf, line)) CHECK("recarrega o fk.conf sozinha", wait_host("fkreload"), "nao percebeu a mudanca em 3 s");
        else bad("recarrega o fk.conf sozinha", "nao consegui gravar o arquivo de teste");
        write_file(path_conf, orig);
        wait_host(EH);
        if (write_file(flag, "x\n")) {
            int off = 0;
            for (int i = 0; i < 30 && !off; i++) {
                if (!host_is(EH)) off = 1; else { struct timespec ts = { 0, 100 * 1000 * 1000 }; nanosleep(&ts, NULL); }
            }
            CHECK("chave 'disabled' desliga na hora", off, "continuou ativa 3 s depois de criar o arquivo");
            remove(flag);
            CHECK("remover 'disabled' religa", wait_host(EH), "nao religou em 3 s");
        } else {
            bad("chave 'disabled' desliga na hora", "nao consegui criar o arquivo de teste");
        }
    }

    printf("RESULT %s (%d checks, %d falhas)\n", fails ? "fail" : "pass", total, fails);
    return fails ? 1 : 0;
}

int main(int argc, char **argv)
{
    int i = 1;
    if (argc > 1 && !strcmp(argv[1], "--libc")) return do_libc();
    while (i < argc && (!strcmp(argv[i], "--quiet") || !strcmp(argv[i], "--fast"))) {
        if (!strcmp(argv[i], "--quiet")) quiet = 1; else fast = 1;
        i++;
    }
    if (argc - i >= 4 && !strcmp(argv[i], "--check")) {
        EU = argv[i + 1]; EG = argv[i + 2]; EH = argv[i + 3];
        return do_check(getenv("FK_CONF"));
    }
    fprintf(stderr, "uso: %s --libc | [--quiet] [--fast] --check USUARIO GRUPO HOST\n", argv[0]);
    return 64;
}

// Excel-Mac-Keys — lanzador. Es lo único que vive dentro de Excel-Mac-Keys.app y casi nunca cambia.
// Arranca el motor (Sources/main.swift) como proceso hijo: macOS atribuye los permisos del hijo
// al lanzador («proceso responsable»). Así el permiso de Accesibilidad queda en UNA entrada,
// «Excel-Mac-Keys», y sobrevive a cada actualización del motor.
//
// Seguridad: como el motor hereda el permiso, el lanzador SÓLO arranca un motor que ningún
// programa del usuario pueda reemplazar: archivo común (no enlace) dentro de
// /Library/Application Support/Excel-Mac-Keys, con el archivo y toda la ruta de dueño root y sin
// escritura para grupo ni otros. El instalador lo copia ahí con sudo. El entorno del hijo se arma
// de cero (sin DYLD_* ni nada heredado del agente).
#include <errno.h>
#include <pwd.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

static const char *kMotor = "/Library/Application Support/Excel-Mac-Keys/excel-mac-keys-motor";
static const char *kRuta[] = { "/", "/Library", "/Library/Application Support",
                               "/Library/Application Support/Excel-Mac-Keys", NULL };
static pid_t hijo = 0;
static void reenviar(int s) { if (hijo > 0) kill(hijo, s); }

static int protegido(const char *ruta, int esArchivo) {
  struct stat st;
  if (lstat(ruta, &st) != 0) { fprintf(stderr, "excel-mac-keys: falta %s (%s)\n", ruta, strerror(errno)); return 0; }
  if (esArchivo ? !S_ISREG(st.st_mode) : !S_ISDIR(st.st_mode)) {
    fprintf(stderr, "excel-mac-keys: %s no es del tipo esperado\n", ruta); return 0;
  }
  if (st.st_uid != 0 || (st.st_mode & (S_IWGRP | S_IWOTH))) {
    fprintf(stderr, "excel-mac-keys: %s debe ser de root y sin escritura para otros; no se arranca\n", ruta);
    return 0;
  }
  return 1;
}

int main(void) {
  for (int i = 0; kRuta[i]; i++) if (!protegido(kRuta[i], 0)) return 78;  // EX_CONFIG
  if (!protegido(kMotor, 1)) return 78;

  struct passwd *pw = getpwuid(getuid());
  char home[1100], user[300];
  snprintf(home, sizeof home, "HOME=%s", pw ? pw->pw_dir : "/");
  snprintf(user, sizeof user, "USER=%s", pw ? pw->pw_name : "");
  char *entorno[] = { home, user, "PATH=/usr/bin:/bin:/usr/sbin:/sbin", "LANG=es_AR.UTF-8", NULL };

  signal(SIGTERM, reenviar); signal(SIGINT, reenviar); signal(SIGHUP, reenviar);
  char *args[] = { (char *)kMotor, NULL };
  if (posix_spawn(&hijo, kMotor, NULL, NULL, args, entorno) != 0) { perror("excel-mac-keys: motor"); return 1; }
  int estado = 0;
  while (waitpid(hijo, &estado, 0) < 0) {}
  return WIFEXITED(estado) ? WEXITSTATUS(estado) : 1;
}

// Teclazo — lanzador. Es lo único que vive dentro de Teclazo.app y casi nunca cambia.
// Arranca el motor (Sources/main.swift, instalado en ~/Library/Application Support/Teclazo/) como
// proceso hijo: macOS atribuye los permisos del hijo al lanzador («proceso responsable»). Así el
// permiso de Accesibilidad queda en UNA entrada, «Teclazo», y sobrevive a cada actualización del
// motor: actualizar no vuelve a pedir el permiso.
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
extern char **environ;
static pid_t hijo = 0;
static void reenviar(int s) { if (hijo > 0) kill(hijo, s); }
int main(void) {
  char motor[1024];
  snprintf(motor, sizeof motor, "%s/Library/Application Support/Teclazo/teclazo-motor", getenv("HOME"));
  signal(SIGTERM, reenviar); signal(SIGINT, reenviar); signal(SIGHUP, reenviar);
  char *args[] = { motor, NULL };
  if (posix_spawn(&hijo, motor, NULL, NULL, args, environ) != 0) { perror("teclazo: motor"); return 1; }
  int estado = 0;
  while (waitpid(hijo, &estado, 0) < 0) {}
  return WIFEXITED(estado) ? WEXITSTATUS(estado) : 1;
}

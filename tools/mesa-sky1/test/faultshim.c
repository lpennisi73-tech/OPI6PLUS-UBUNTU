/* Simule, pour un seul processus, la perte du groupe panthor pendant un reset GPU.
 * FS_AT=n° de l'envoi où la panne commence, FS_SECS=durée, FS_MODE=create|heap|submit
 * (étape de la recréation du contexte qui échoue pendant la panne). Le GPU n'est pas touché. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include "drm-uapi/panthor_drm.h"
static pthread_mutex_t l = PTHREAD_MUTEX_INITIALIZER;
static int (*real)(int, unsigned long, void *);
static long nsub, nfail, at = -1; static double t0 = -1, secs; static const char *mode;
static unsigned char dead[4096], known[4096];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
int ioctl(int fd, unsigned long req, ...)
{
   va_list a; va_start(a, req); void *p = va_arg(a, void *); va_end(a);
   if (!real) { real = dlsym(RTLD_NEXT, "ioctl"); at = atol(getenv("FS_AT")); secs = atof(getenv("FS_SECS")); mode = getenv("FS_MODE"); }
   int nr = _IOC_NR(req) - 0x40;
   if (_IOC_TYPE(req) != 'd' || nr < 0 || nr > DRM_PANTHOR_BO_QUERY_INFO) return real(fd, req, p);
   pthread_mutex_lock(&l);
   int in = t0 >= 0 && now() - t0 < secs, kill = 0; unsigned h = 0;
   if (nr == DRM_PANTHOR_GROUP_SUBMIT) {
      h = ((struct drm_panthor_group_submit *)p)->group_handle & 4095;
      if (++nsub == at) { t0 = now(); in = 1; memcpy(dead, known, sizeof dead); fprintf(stderr, "[shim] panne simulée, envoi %ld\n", nsub); }
      if (dead[h] || (in && !strcmp(mode, "submit"))) kill = EINVAL;
   } else if (nr == DRM_PANTHOR_GROUP_CREATE && in && !strcmp(mode, "create")) kill = EIO;
   else if (nr == DRM_PANTHOR_TILER_HEAP_CREATE && in && !strcmp(mode, "heap")) kill = EIO;
   if (kill) nfail++;
   pthread_mutex_unlock(&l);
   if (kill) { errno = kill; return -1; }
   /* le noyau remet la structure à zéro : garder le numéro du groupe avant l'appel */
   if (nr == DRM_PANTHOR_GROUP_GET_STATE) h = ((struct drm_panthor_group_get_state *)p)->group_handle & 4095;
   int r = real(fd, req, p);
   if (t0 >= 0 && getenv("FS_TRACE")) fprintf(stderr, "[shim] nr=%d r=%d errno=%d\n", nr, r, r ? errno : 0);
   if (!r && nr == DRM_PANTHOR_GROUP_CREATE) { h = ((struct drm_panthor_group_create *)p)->group_handle & 4095; known[h] = 1; dead[h] = 0; }
   if (nr == DRM_PANTHOR_GROUP_GET_STATE) { struct drm_panthor_group_get_state *s = p;
      if (dead[h]) { s->state = DRM_PANTHOR_GROUP_STATE_TIMEDOUT; return 0; } }
   return r;
}
__attribute__((destructor)) static void fin(void){fprintf(stderr,"[shim] envois=%ld refus simulés=%ld\n",nsub,nfail);}

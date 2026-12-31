/* Dessine hors écran (sans fenêtre) pendant N s et contrôle la couleur obtenue. */
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES2/gl2.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
static GLuint sh(GLenum t,const char*s){GLuint x=glCreateShader(t);glShaderSource(x,1,&s,0);glCompileShader(x);return x;}
int main(int c,char**v){
 double dur=c>1?atof(v[1]):5;
 PFNEGLGETPLATFORMDISPLAYEXTPROC g=(void*)eglGetProcAddress("eglGetPlatformDisplayEXT");
 EGLDisplay d=g(EGL_PLATFORM_SURFACELESS_MESA,EGL_DEFAULT_DISPLAY,0);
 if(!eglInitialize(d,0,0))return 2; eglBindAPI(EGL_OPENGL_ES_API);
 EGLint ca[]={EGL_SURFACE_TYPE,EGL_PBUFFER_BIT,EGL_RENDERABLE_TYPE,EGL_OPENGL_ES2_BIT,EGL_NONE},xa[]={EGL_CONTEXT_CLIENT_VERSION,2,EGL_NONE},n;EGLConfig cf;
 eglChooseConfig(d,ca,&cf,1,&n);EGLContext x=eglCreateContext(d,cf,0,xa);
 if(!eglMakeCurrent(d,EGL_NO_SURFACE,EGL_NO_SURFACE,x))return 3;
 printf("%s | %s\n",glGetString(GL_RENDERER),glGetString(GL_VERSION));fflush(stdout);
 GLuint t,f;glGenTextures(1,&t);glBindTexture(GL_TEXTURE_2D,t);glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA,512,512,0,GL_RGBA,GL_UNSIGNED_BYTE,0);
 glGenFramebuffers(1,&f);glBindFramebuffer(GL_FRAMEBUFFER,f);glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,t,0);
 GLuint p=glCreateProgram();glAttachShader(p,sh(GL_VERTEX_SHADER,"attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}"));
 glAttachShader(p,sh(GL_FRAGMENT_SHADER,"precision mediump float;uniform float g;void main(){gl_FragColor=vec4(1.,g,0.,1.);}"));glLinkProgram(p);glUseProgram(p);
 static const float q[]={-1,-1,3,-1,-1,3};glVertexAttribPointer(0,2,GL_FLOAT,0,0,q);glBindAttribLocation(p,0,"a");glEnableVertexAttribArray(glGetAttribLocation(p,"a"));
 glVertexAttribPointer(glGetAttribLocation(p,"a"),2,GL_FLOAT,0,0,q);glViewport(0,0,512,512);
 long i=0,bad=0,last=-1;double s=now(),mx=0;
 while(now()-s<dur){double a=now();int k=i&255;glClearColor(0,0,1,1);glClear(GL_COLOR_BUFFER_BIT);glUniform1f(glGetUniformLocation(p,"g"),k/255.f);glDrawArrays(GL_TRIANGLES,0,3);
  unsigned char o[4]={0};glReadPixels(256,256,1,1,GL_RGBA,GL_UNSIGNED_BYTE,o);
  if(o[0]!=255||abs(o[1]-k)>1||o[2]){bad++;last=i;}i++;double e=now()-a;if(e>mx)mx=e;usleep(5000);}
 printf("images=%ld fausses=%ld derniere_fausse=%ld plus_longue=%.2fs %s\n",i,bad,last,mx,last<i-50?"RENDU OK A LA FIN":"RENDU FAUX A LA FIN");return 0;}

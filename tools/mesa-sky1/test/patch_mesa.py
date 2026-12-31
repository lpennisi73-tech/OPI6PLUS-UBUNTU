import sys
root = sys.argv[1]
def edit(path, pairs):
    p = f"{root}/{path}"; s = open(p).read()
    for old, new in pairs:
        if s.count(old) != 1:
            sys.exit(f"{path}: motif trouvé {s.count(old)} fois : {old[:60]!r}")
        s = s.replace(old, new)
    open(p, "w").write(s)

csf = "src/gallium/drivers/panfrost/pan_csf.c"
edit(csf, [
# 1. Ne jamais émettre le descripteur du tiler avec un contexte non initialisé
("""   if (!batch->csf.pending_tiler_desc)
      return;
""",
"""   if (!batch->csf.pending_tiler_desc)
      return;

   /* The context lost its resources (failed re-initialization after a GPU
    * reset): the batch will not be submitted, don't touch freed BOs. */
   if (!ctx->csf.is_init)
      return;
"""),
# 2. save_bo peut être NULL si le contexte n'est pas initialisé
("""   ctx->dump_addr = batch->ctx->csf.tiler_oom_handler.save_bo->ptr.gpu;""",
"""   ctx->dump_addr = batch->ctx->csf.tiler_oom_handler.save_bo
                       ? batch->ctx->csf.tiler_oom_handler.save_bo->ptr.gpu
                       : 0;"""),
# 3. Soumission : retenter l'initialisation, sinon abandonner le batch
("""   int ret;

   /* Close the batch before submitting. */
   ret = csf_emit_batch_end(batch);""",
"""   int ret;

   /* A previous re-initialization failed (e.g. the GPU was still being
    * reset): try again. In any case, drop the batch: it was recorded without
    * a valid tiler context. */
   if (!batch->ctx->csf.is_init) {
      GENX(csf_init_context)(batch->ctx);
      mesa_loge("context was lost, dropping batch");
      return -1;
   }

   /* Close the batch before submitting. */
   ret = csf_emit_batch_end(batch);"""),
# 4. Journaliser l'étape qui échoue, et ne pas laisser de pointeurs pendants
("""err_g_submit:
   panfrost_bo_unreference(cs_bo);
err_tiler_heap_cs_bo:
   panfrost_bo_unreference(ctx->csf.tmp_geom_bo);
err_tiler_heap_tmp_geom_bo:
   panfrost_bo_unreference(ctx->csf.heap.desc_bo);
err_tiler_heap_desc_bo:
   pan_kmod_ioctl(panfrost_device_fd(dev),
                  DRM_IOCTL_PANTHOR_TILER_HEAP_DESTROY, &thd);
err_tiler_heap:
   pan_kmod_ioctl(panfrost_device_fd(dev), DRM_IOCTL_PANTHOR_GROUP_DESTROY,
                  &gd);
err_group_create:
   return -1;""",
"""err_g_submit:
   panfrost_bo_unreference(cs_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.cs_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.save_bo);
   ctx->csf.tiler_oom_handler.cs_bo = NULL;
   ctx->csf.tiler_oom_handler.save_bo = NULL;
err_tiler_heap_cs_bo:
   panfrost_bo_unreference(ctx->csf.tmp_geom_bo);
   ctx->csf.tmp_geom_bo = NULL;
err_tiler_heap_tmp_geom_bo:
   panfrost_bo_unreference(ctx->csf.heap.desc_bo);
   ctx->csf.heap.desc_bo = NULL;
err_tiler_heap_desc_bo:
   pan_kmod_ioctl(panfrost_device_fd(dev),
                  DRM_IOCTL_PANTHOR_TILER_HEAP_DESTROY, &thd);
err_tiler_heap:
   pan_kmod_ioctl(panfrost_device_fd(dev), DRM_IOCTL_PANTHOR_GROUP_DESTROY,
                  &gd);
err_group_create:
   mesa_loge("CSF context initialization failed (ret=%d, errno=%d)", ret,
             errno);
   return -1;"""),
("""   panfrost_bo_unreference(ctx->csf.tmp_geom_bo);
   panfrost_bo_unreference(ctx->csf.heap.desc_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.cs_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.save_bo);
   ctx->csf.is_init = false;""",
"""   panfrost_bo_unreference(ctx->csf.tmp_geom_bo);
   panfrost_bo_unreference(ctx->csf.heap.desc_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.cs_bo);
   panfrost_bo_unreference(ctx->csf.tiler_oom_handler.save_bo);
   ctx->csf.tmp_geom_bo = NULL;
   ctx->csf.heap.desc_bo = NULL;
   ctx->csf.tiler_oom_handler.cs_bo = NULL;
   ctx->csf.tiler_oom_handler.save_bo = NULL;
   ctx->csf.is_init = false;"""),
])

ctxf = "src/gallium/drivers/panfrost/pan_context.c"
edit(ctxf, [
("""   pan_screen(ctx->base.screen)->vtbl.context_cleanup(ctx);
   ASSERTED int ret = pan_screen(ctx->base.screen)->vtbl.context_init(ctx);
   assert(!ret);
}""",
"""   pan_screen(ctx->base.screen)->vtbl.context_cleanup(ctx);

   /* The kernel may still be resetting the GPU when we get there: creating
    * the new group can fail for a while. Retry for a few seconds instead of
    * leaving the context with freed resources. If it still fails, the
    * backend retries at the next submission. */
   int ret = -1;
   for (unsigned attempt = 0, delay_ms = 50; attempt < 10; attempt++) {
      ret = pan_screen(ctx->base.screen)->vtbl.context_init(ctx);
      if (!ret)
         break;

      mesa_loge("context re-initialization failed (attempt %u), retrying in "
                "%u ms", attempt + 1, delay_ms);
      os_time_sleep(delay_ms * 1000);
      delay_ms = MIN2(delay_ms * 2, 1000);
   }

   if (ret)
      mesa_loge("could not re-initialize the context, will retry later");
}"""),
])
print("patch OK")

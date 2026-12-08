/* LD_PRELOAD for app processes. The Mali driver, loaded by libhybris, addresses
 * its thread-local data at a fixed distance past the thread pointer that glibc
 * never reserved, so new threads fault. Reserve that static TLS up front. */
__thread char hybris_tls_pad[16384] __attribute__((tls_model("initial-exec"), used, aligned(16)));
void *hybris_tls_pad_address(void) { return hybris_tls_pad; }

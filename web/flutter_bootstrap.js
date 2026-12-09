{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load().catch(() => {
  window.dispatchEvent(new Event('portal-startup-error'));
});

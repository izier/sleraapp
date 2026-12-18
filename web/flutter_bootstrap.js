{{flutter_js}}
{{flutter_build_config}}

const _sleraBuildVersion = {{flutter_service_worker_version}};
if (
  _sleraBuildVersion &&
  window._flutter &&
  _flutter.buildConfig &&
  Array.isArray(_flutter.buildConfig.builds)
) {
  for (const build of _flutter.buildConfig.builds) {
    if (build && build.mainJsPath && !build.mainJsPath.includes('?')) {
      build.mainJsPath = `${build.mainJsPath}?v=${encodeURIComponent(_sleraBuildVersion)}`;
    }
  }
}

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: _sleraBuildVersion,
  },
});

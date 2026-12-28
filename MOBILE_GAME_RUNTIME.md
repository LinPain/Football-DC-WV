# Mobile game runtime decision

## Decision

Use Flutter as the installable Android/iOS shell and load the existing deployed
web app in the platform WebView. The website keeps ownership of navigation,
authentication, Three.js rendering, the shared TypeScript simulation, REST and
Socket.IO sessions. The default web URL is `https://footbal.deeplearn.vn/` and
can be overridden at build time with `--dart-define=DC_WEB_URL=...`.

## WebView lifecycle

The app opens the hosted site directly. All gameplay, including solo matches,
runs on the site. The Flutter project contains no standalone engine or renderer.

Loading progress updates only the indicator. Navigation keeps the same WebView
and uses the platform HTTP cache. A main-frame failure or a 25-second timeout
offers a manual retry. Retry creates a new controller and ignores late callbacks
from the old one. Normal backgrounding and resume do not reload the page.

For performance work, measure the web canvas and WebGL frame times separately
from the Flutter shell. Flutter frame timings alone cannot measure gameplay FPS.

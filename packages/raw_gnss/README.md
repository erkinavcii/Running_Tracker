# raw_gnss

Local Flutter plugin used by Sprint Tracker. Streams every fix from Android's
hardware `gps` provider (`LocationManager.GPS_PROVIDER`, minTime 0) including
Doppler speed and its accuracy.

On iOS, which has no raw GPS provider, it streams Core Location fixes at
`BestForNavigation` with the fitness activity type, no distance filter and no
automatic pausing, with background updates on (the app must declare the
`location` background mode). `elapsedRealtimeNanos` is the fix time on the
system uptime clock, so `FixClock` works the same way.

It is a real plugin (not a channel in `MainActivity`) so it is registered in
every Flutter engine, including the one the foreground tracking service
starts. The host app must hold location permission before listening.

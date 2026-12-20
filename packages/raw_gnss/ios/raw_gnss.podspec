# CocoaPods twin of ios/raw_gnss/Package.swift.
Pod::Spec.new do |s|
  s.name             = 'raw_gnss'
  s.version          = '0.1.0'
  s.summary          = 'Location fixes for the run tracker (iOS: Core Location).'
  s.homepage         = 'https://github.com/erkinavcii/Running_Tracker'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'Erkin Avcı' => 'erkinavcii@users.noreply.github.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'raw_gnss/Sources/raw_gnss/**/*.swift'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end

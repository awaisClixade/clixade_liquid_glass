#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint clixade_liquid_glass.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'clixade_liquid_glass'
  s.version          = '1.0.0'
  s.summary          = 'Native Liquid Glass views for Flutter.'
  s.description      = <<-DESC
UIKit glass views shown through Flutter platform views (a glass shape and a
UITabBar), so iOS 26 draws its own Liquid Glass.
                       DESC
  # TODO: set the team's real repo URL and contact before sharing outside.
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Clixade' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'clixade_liquid_glass/Sources/clixade_liquid_glass/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'clixade_liquid_glass_privacy' => ['clixade_liquid_glass/Sources/clixade_liquid_glass/PrivacyInfo.xcprivacy']}
end

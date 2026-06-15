platform :ios, '16.0'

target 'Debridflix' do
  use_frameworks!
  pod 'MobileVLCKit', '~> 3.6'

  target 'DebridflixTests' do
    inherit! :search_paths
  end

  target 'DebridflixUITests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
    end
  end
end

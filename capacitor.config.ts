import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.nerdsbattle.app',
  appName: 'NerdsBattle',
  webDir: 'dist',
  android: {
    // L'app charge ses pages depuis https://localhost : mêmes règles que le site.
    allowMixedContent: false,
  },
  plugins: {
    SplashScreen: {
      launchShowDuration: 800,
      backgroundColor: '#F3F2F8',
      showSpinner: false,
    },
  },
};

export default config;

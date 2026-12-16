import type { CameraInfoPlugin } from './definitions';
import { registerPlugin } from '@capacitor/core';

const CameraInfo = registerPlugin<CameraInfoPlugin>('CameraInfo', {
  web: () => import('./web').then((module) => new module.CameraInfoWeb()),
});

export * from './definitions';
export { CameraInfo };

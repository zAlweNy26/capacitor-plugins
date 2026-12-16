import type { SoundPlugin } from './definitions'

import { registerPlugin } from '@capacitor/core'

const Sound = registerPlugin<SoundPlugin>('Sound', {
  web: () => import('./web').then(m => new m.SoundWeb()),
})

export * from './definitions'
export { Sound }

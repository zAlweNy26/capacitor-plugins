import { describe, expect, it } from 'vitest';

describe('camera plugin module', () => {
  it('exports the CameraInfo plugin', async () => {
    const mod = await import('../index');

    expect(mod.CameraInfo).toBeDefined();
  });
});

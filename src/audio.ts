import type { Cue } from './simulation'

export class GameAudio {
  private context?: AudioContext
  enabled = true

  unlock() {
    if (!this.enabled) return
    try {
      this.context ??= new AudioContext()
      void this.context.resume().catch(() => {})
    } catch {
      // Silent play remains available.
    }
  }

  play(cues: Cue[]) {
    if (!this.enabled || this.context?.state !== 'running' || !cues.length) return
    if (cues.includes('lost')) this.tone([294, 220, 165], 0.1, 'triangle')
    else if (cues.includes('warning')) this.tone([164, 164], 0.085, 'triangle')
    else if (cues.includes('chain')) this.tone([523, 659, 784], 0.07, 'sine')
    else if (cues.includes('link')) this.tone([392, 523], 0.045, 'sine')
    else if (cues.includes('delivery')) this.tone([330], 0.02, 'sine')
    else if (cues.includes('place')) this.tone([205], 0.06, 'triangle')
    else if (cues.includes('green')) this.tone([275], 0.025, 'triangle')
  }

  private tone(notes: number[], volume: number, type: OscillatorType) {
    const ctx = this.context!
    notes.forEach((frequency, index) => {
      const time = ctx.currentTime + index * 0.095
      const oscillator = ctx.createOscillator()
      const gain = ctx.createGain()
      oscillator.type = type
      oscillator.frequency.value = frequency
      gain.gain.setValueAtTime(0.001, time)
      gain.gain.exponentialRampToValueAtTime(volume, time + 0.012)
      gain.gain.exponentialRampToValueAtTime(0.001, time + 0.14)
      oscillator.connect(gain).connect(ctx.destination)
      oscillator.start(time)
      oscillator.stop(time + 0.15)
      oscillator.onended = () => { oscillator.disconnect(); gain.disconnect() }
    })
  }
}

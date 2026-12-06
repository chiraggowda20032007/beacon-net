import { useCallback, useEffect, useRef, useState } from 'react'
import { listenForSosRequestAdded } from '../alerts/sosAddedEvent'

function playSiren(context: AudioContext): void {
  const startAt = context.currentTime
  const oscillator = context.createOscillator()
  const overtone = context.createOscillator()
  const gain = context.createGain()
  const overtoneGain = context.createGain()

  oscillator.type = 'sawtooth'
  oscillator.frequency.setValueAtTime(900, startAt)
  oscillator.frequency.linearRampToValueAtTime(1500, startAt + 0.28)
  oscillator.frequency.linearRampToValueAtTime(900, startAt + 0.56)
  oscillator.frequency.linearRampToValueAtTime(1500, startAt + 0.84)
  oscillator.frequency.linearRampToValueAtTime(900, startAt + 1.12)
  overtone.type = 'sine'
  overtone.frequency.setValueAtTime(1800, startAt)
  overtone.frequency.linearRampToValueAtTime(3000, startAt + 0.28)
  overtone.frequency.linearRampToValueAtTime(1800, startAt + 0.56)
  overtone.frequency.linearRampToValueAtTime(3000, startAt + 0.84)
  overtone.frequency.linearRampToValueAtTime(1800, startAt + 1.12)
  gain.gain.setValueAtTime(0.0001, startAt)
  gain.gain.linearRampToValueAtTime(0.045, startAt + 0.04)
  gain.gain.setValueAtTime(0.045, startAt + 1.02)
  gain.gain.linearRampToValueAtTime(0.0001, startAt + 1.2)
  overtoneGain.gain.setValueAtTime(0.0001, startAt)
  overtoneGain.gain.linearRampToValueAtTime(0.009, startAt + 0.04)
  overtoneGain.gain.setValueAtTime(0.009, startAt + 1.02)
  overtoneGain.gain.linearRampToValueAtTime(0.0001, startAt + 1.2)

  oscillator.connect(gain)
  overtone.connect(overtoneGain)
  gain.connect(context.destination)
  overtoneGain.connect(context.destination)
  oscillator.start(startAt)
  overtone.start(startAt)
  oscillator.stop(startAt + 1.22)
  overtone.stop(startAt + 1.22)
}

export function useNewRequestAlert() {
  const [soundEnabled, setSoundEnabled] = useState(false)
  const [soundError, setSoundError] = useState<string | null>(null)
  const [flashingRequestIds, setFlashingRequestIds] = useState<Set<string>>(
    () => new Set(),
  )
  const audioContext = useRef<AudioContext | null>(null)
  const flashTimers = useRef<Map<string, number>>(new Map())

  const toggleSound = useCallback(async () => {
    if (soundEnabled) {
      setSoundEnabled(false)
      setSoundError(null)
      return
    }

    try {
      const AudioContextConstructor = window.AudioContext
      if (!AudioContextConstructor) {
        setSoundError('Audio is not supported by this browser.')
        return
      }

      const context = audioContext.current?.state === 'closed'
        ? new AudioContextConstructor()
        : audioContext.current ?? new AudioContextConstructor()
      audioContext.current = context
      await context.resume()
      if (context.state !== 'running') {
        throw new Error('The browser did not enable audio playback.')
      }

      setSoundEnabled(true)
      setSoundError(null)
    } catch (error) {
      setSoundError(error instanceof Error ? error.message : 'Could not enable sound.')
    }
  }, [soundEnabled])

  useEffect(() => {
    const unsubscribe = listenForSosRequestAdded((requestId) => {
      setFlashingRequestIds((current) => new Set(current).add(requestId))

      const previousTimer = flashTimers.current.get(requestId)
      if (previousTimer !== undefined) window.clearTimeout(previousTimer)
      const timer = window.setTimeout(() => {
        setFlashingRequestIds((current) => {
          const next = new Set(current)
          next.delete(requestId)
          return next
        })
        flashTimers.current.delete(requestId)
      }, 3000)
      flashTimers.current.set(requestId, timer)

      const context = audioContext.current
      if (soundEnabled && context?.state === 'running') playSiren(context)
    })

    return () => {
      unsubscribe()
      for (const timer of flashTimers.current.values()) window.clearTimeout(timer)
      flashTimers.current.clear()
      if (audioContext.current?.state !== 'closed') {
        void audioContext.current?.close()
      }
    }
  }, [])

  return { soundEnabled, soundError, toggleSound, flashingRequestIds }
}

import { describe, expect, it } from 'vitest'
import { SWIPE_DISTANCE, swipePath } from '../src/swipe'
import type { Point } from '../src/board'

const directions: Record<'east' | 'north', Point> = { east: [108, 37], north: [36, -96] }

describe('board swipes', () => {
  it('maps short right and up flicks anywhere on the board to the avenues', () => {
    expect(swipePath([25, 0], directions)).toEqual(['W', 'M', 'E'])
    expect(swipePath([0, -25], directions)).toEqual(['S', 'M', 'N'])
  })

  it('also follows the streets at the camera angle', () => {
    expect(swipePath([28, 9], directions, 'W')).toEqual(['W', 'M', 'E'])
    expect(swipePath([9, -28], directions, 'S')).toEqual(['S', 'M', 'N'])
  })

  it('offers two lights when the swipe starts at Market', () => {
    expect(swipePath([25, 0], directions, 'M')).toEqual(['M', 'E'])
    expect(swipePath([0, -25], directions, 'M')).toEqual(['M', 'N'])
  })

  it('ignores tap jitter and swipes against traffic', () => {
    expect(swipePath([SWIPE_DISTANCE - 1, 0], directions)).toEqual([])
    expect(swipePath([-35, 0], directions)).toEqual([])
    expect(swipePath([0, 35], directions)).toEqual([])
  })
})

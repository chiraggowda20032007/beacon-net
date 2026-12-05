import type { SosRequest } from '../types'

export const mockRequests: SosRequest[] = [
  {
    id: 'SOS-2048',
    name: 'Ananya Rao',
    emergencyType: 'Cardiac emergency',
    bloodGroup: 'O−',
    lat: 19.076,
    lng: 72.8777,
    locationAgeSeconds: 18,
    createdAt: new Date('2026-12-05T10:42:18+05:30'),
    status: 'new',
  },
  {
    id: 'SOS-2047',
    name: 'Rohan Mehta',
    emergencyType: 'Trapped / unable to move',
    bloodGroup: 'B+',
    lat: 19.0824,
    lng: 72.8812,
    locationAgeSeconds: 42,
    createdAt: new Date('2026-12-05T10:41:54+05:30'),
    status: 'acknowledged',
  },
  {
    id: 'SOS-2046',
    name: 'Priya Shah',
    emergencyType: 'Medical assistance',
    bloodGroup: 'A+',
    lat: 19.068,
    lng: 72.869,
    locationAgeSeconds: 76,
    createdAt: new Date('2026-12-05T10:40:51+05:30'),
    status: 'new',
  },
]

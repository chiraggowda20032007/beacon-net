import { Timestamp, type DocumentData, type QueryDocumentSnapshot } from 'firebase/firestore'

export type Status = 'new' | 'acknowledged' | 'resolved'

export interface SosRequest {
  id: string
  name: string
  emergencyType: string
  bloodGroup: string
  lat: number | null
  lng: number | null
  locationAvailable: boolean
  locationAgeSeconds: number | null
  createdAt: Date
  status: Status
}

const fields = {
  patientName: 'patientName',
  emergencyType: 'emergencyType',
  message: 'message',
  bloodGroup: 'bloodGroup',
  latitude: 'latitude',
  longitude: 'longitude',
  locationAgeSeconds: 'locationAgeSeconds',
  createdAt: 'createdAt',
  status: 'status',
} as const

function stringOr(value: unknown, fallback: string): string {
  return typeof value === 'string' && value.trim() ? value.trim() : fallback
}

function numberOrNull(value: unknown): number | null {
  return typeof value === 'number' && Number.isFinite(value) ? value : null
}

function dateOrEpoch(value: unknown): Date {
  if (value instanceof Timestamp) return value.toDate()
  if (value instanceof Date && Number.isFinite(value.getTime())) return value
  return new Date(0)
}

function statusOrNew(value: unknown): Status {
  if (value === 'pending' || value === 'new') return 'new'
  if (value === 'acknowledged' || value === 'resolved') return value
  return 'new'
}

export function fromDoc(
  snapshot: QueryDocumentSnapshot<DocumentData>,
): SosRequest {
  const data = snapshot.data()
  const latitude = numberOrNull(data[fields.latitude])
  const longitude = numberOrNull(data[fields.longitude])
  const hasValidCoordinates = latitude !== null
    && longitude !== null
    && Math.abs(latitude) <= 90
    && Math.abs(longitude) <= 180
  const locationAvailable = data.locationAvailable === true
    || (
      data.locationAvailable !== false
      && hasValidCoordinates
      && (latitude !== 0 || longitude !== 0)
    )
  const createdAt = dateOrEpoch(data[fields.createdAt])
  const locationAgeSeconds = numberOrNull(data[fields.locationAgeSeconds])

  return {
    id: snapshot.id,
    name: stringOr(data[fields.patientName], 'Unknown patient'),
    emergencyType: stringOr(
      data[fields.emergencyType],
      stringOr(data[fields.message], 'Emergency not specified'),
    ),
    bloodGroup: stringOr(data[fields.bloodGroup], '—'),
    lat: hasValidCoordinates ? latitude : null,
    lng: hasValidCoordinates ? longitude : null,
    locationAvailable: locationAvailable && hasValidCoordinates,
    locationAgeSeconds: locationAvailable ? locationAgeSeconds : null,
    createdAt,
    status: statusOrNew(data[fields.status]),
  }
}

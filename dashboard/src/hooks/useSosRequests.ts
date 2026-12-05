import { useEffect, useState } from 'react'
import { collection, onSnapshot, query, where } from 'firebase/firestore'
import { db } from '../firebase'
import { fromDoc, type SosRequest } from '../types'
import { publishSosRequestAdded } from '../alerts/sosAddedEvent'

interface UseSosRequestsResult {
  requests: SosRequest[]
  loading: boolean
  error: string | null
}

export function useSosRequests(): UseSosRequestsResult {
  const [requests, setRequests] = useState<SosRequest[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    if (!db) {
      setError('Firebase is not configured. Add the Firebase Web settings to .env.local.')
      setLoading(false)
      return
    }

    const activeRequests = query(
      collection(db, 'sos_requests'),
      where('status', 'in', ['pending', 'acknowledged']),
    )

    let initialLoadComplete = false

    return onSnapshot(
      activeRequests,
      { includeMetadataChanges: true },
      (snapshot) => {
        if (initialLoadComplete) {
          for (const change of snapshot.docChanges()) {
            if (change.type === 'added') publishSosRequestAdded(change.doc.id)
          }
        } else if (!snapshot.metadata.fromCache) {
          initialLoadComplete = true
        }

        setRequests(snapshot.docs.map(fromDoc))
        setError(null)
        setLoading(false)
      },
      (snapshotError) => {
        setError(snapshotError.message)
        setLoading(false)
      },
    )
  }, [])

  return { requests, loading, error }
}

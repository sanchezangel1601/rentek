import { Injectable } from '@nestjs/common';

export interface RouteEstimate {
  distanceMeters: number;
  durationSeconds: number;
  source: 'google_maps' | 'straight_line_estimate';
}

@Injectable()
export class GoogleMapsService {
  async estimate(destination: { lat: number; lng: number }): Promise<RouteEstimate> {
    const apiKey = process.env.GOOGLE_MAPS_API_KEY;
    const origin = {
      lat: Number(process.env.DEPOT_LAT ?? '21.036'),
      lng: Number(process.env.DEPOT_LNG ?? '-89.643'),
    };

    if (!apiKey) {
      const distance = this.haversineMeters(origin, destination);
      return {
        distanceMeters: Math.round(distance * 1.35),
        durationSeconds: Math.round((distance * 1.35) / (35_000 / 3600)),
        source: 'straight_line_estimate',
      };
    }

    const response = await fetch(
      'https://routes.googleapis.com/directions/v2:computeRoutes',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': 'routes.distanceMeters,routes.duration',
        },
        body: JSON.stringify({
          origin: { location: { latLng: { latitude: origin.lat, longitude: origin.lng } } },
          destination: {
            location: {
              latLng: { latitude: destination.lat, longitude: destination.lng },
            },
          },
          travelMode: 'DRIVE',
        }),
        signal: AbortSignal.timeout(10_000),
      },
    );

    if (!response.ok) {
      throw new Error(`Google Routes API returned HTTP ${response.status}`);
    }

    const data = (await response.json()) as {
      routes?: Array<{ distanceMeters?: number; duration?: string }>;
    };
    const route = data.routes?.[0];
    if (!route?.distanceMeters || !route.duration) {
      throw new Error('Google Routes API returned no usable route');
    }

    return {
      distanceMeters: route.distanceMeters,
      durationSeconds: Number.parseInt(route.duration, 10),
      source: 'google_maps',
    };
  }

  private haversineMeters(
    origin: { lat: number; lng: number },
    destination: { lat: number; lng: number },
  ): number {
    const radians = (degrees: number) => (degrees * Math.PI) / 180;
    const latitudeDelta = radians(destination.lat - origin.lat);
    const longitudeDelta = radians(destination.lng - origin.lng);
    const a =
      Math.sin(latitudeDelta / 2) ** 2 +
      Math.cos(radians(origin.lat)) *
        Math.cos(radians(destination.lat)) *
        Math.sin(longitudeDelta / 2) ** 2;
    return 6_371_000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  }
}

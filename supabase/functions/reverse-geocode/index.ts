// ============================================================================
// ASPIRA — Supabase Edge Function: reverse-geocode
// ----------------------------------------------------------------------------
// Mengonversi koordinat (latitude, longitude) menjadi alamat singkat bahasa
// Indonesia untuk platform yang tidak didukung SDK geocoding native
// (Web, Windows, Linux) serta sebagai cadangan saat SDK native gagal.
//
// Rujukan: RANCANGAN.md §3.3, §17 (aturan OpenStreetMap/Nominatim), Issue #12
//
// Aturan keamanan & keandalan:
// - Alamat bersifat opsional (nullable): kegagalan di sini tidak boleh
//   menghalangi pengiriman laporan.
// - Wajib mengirim header User-Agent yang jelas sesuai kebijakan Nominatim.
// - Tidak menyimpan kunci rahasia di kode sumber; bila memakai provider lain
//   atau URL khusus, atur lewat Supabase Secrets (NOMINATIM_BASE_URL,
//   GEOCODER_USER_AGENT).
// ============================================================================

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const REQUEST_TIMEOUT_MS = 5000;
const DEFAULT_BASE_URL = "https://nominatim.openstreetmap.org";
const DEFAULT_USER_AGENT =
  "ASPIRA-LaporWarga/1.0 (https://github.com/aamsetiana/aspira)";

interface ReverseGeocodeRequest {
  latitude?: unknown;
  longitude?: unknown;
}

interface NominatimAddress {
  road?: string;
  house_number?: string;
  neighbourhood?: string;
  hamlet?: string;
  suburb?: string;
  village?: string;
  town?: string;
  city_district?: string;
  municipality?: string;
  city?: string;
  county?: string;
  state?: string;
}

interface NominatimResponse {
  display_name?: string;
  address?: NominatimAddress;
  error?: string;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json; charset=utf-8",
    },
  });
}

function isValidCoordinate(
  latitude: unknown,
  longitude: unknown,
): latitude is number {
  if (typeof latitude !== "number" || typeof longitude !== "number") {
    return false;
  }
  if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) {
    return false;
  }
  return latitude >= -90 && latitude <= 90 && longitude >= -180 &&
    longitude <= 180;
}

function formatAddress(data: NominatimResponse): string | null {
  const addr = data.address;
  if (addr) {
    const street = [addr.road?.trim(), addr.house_number?.trim()]
      .filter((part): part is string => Boolean(part))
      .join(" ");

    const candidates = [
      street,
      addr.neighbourhood?.trim() || addr.hamlet?.trim() || addr.suburb?.trim(),
      addr.village?.trim(),
      addr.city_district?.trim() ||
        addr.municipality?.trim() ||
        addr.town?.trim() ||
        addr.city?.trim() ||
        addr.county?.trim(),
    ].filter((part): part is string => Boolean(part));

    // Hilangkan duplikat tanpa membedakan huruf besar/kecil.
    const unique: string[] = [];
    const seen = new Set<string>();
    for (const part of candidates) {
      const key = part.toLowerCase();
      if (!seen.has(key)) {
        seen.add(key);
        unique.push(part);
      }
    }

    if (unique.length > 0) {
      return unique.join(", ");
    }
  }

  const fallback = data.display_name?.trim();
  return fallback && fallback.length > 0 ? fallback : null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return jsonResponse({ address: null, error: "Method not allowed" }, 405);
  }

  let payload: ReverseGeocodeRequest;
  try {
    payload = await req.json() as ReverseGeocodeRequest;
  } catch {
    return jsonResponse({ address: null, error: "Invalid JSON body" }, 400);
  }

  const { latitude, longitude } = payload ?? {};
  if (
    !isValidCoordinate(latitude, longitude) ||
    typeof longitude !== "number"
  ) {
    return jsonResponse(
      { address: null, error: "latitude/longitude tidak valid" },
      400,
    );
  }

  const baseUrl = (Deno.env.get("NOMINATIM_BASE_URL") ?? DEFAULT_BASE_URL)
    .replace(/\/+$/, "");
  const userAgent = Deno.env.get("GEOCODER_USER_AGENT") ?? DEFAULT_USER_AGENT;

  const url = new URL(`${baseUrl}/reverse`);
  url.searchParams.set("format", "jsonv2");
  url.searchParams.set("lat", String(latitude));
  url.searchParams.set("lon", String(longitude));
  url.searchParams.set("zoom", "18");
  url.searchParams.set("addressdetails", "1");
  url.searchParams.set("accept-language", "id");

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);

  try {
    const response = await fetch(url.toString(), {
      method: "GET",
      headers: {
        "User-Agent": userAgent,
        "Accept": "application/json",
      },
      signal: controller.signal,
    });

    if (!response.ok) {
      return jsonResponse(
        { address: null },
        response.status === 404 ? 200 : 502,
      );
    }

    const data = await response.json() as NominatimResponse;
    if (data.error) {
      return jsonResponse({ address: null }, 200);
    }

    return jsonResponse({ address: formatAddress(data) }, 200);
  } catch {
    return jsonResponse({ address: null }, 502);
  } finally {
    clearTimeout(timeoutId);
  }
});

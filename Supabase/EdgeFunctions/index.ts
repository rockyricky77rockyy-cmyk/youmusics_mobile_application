import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import CryptoJS from "npm:crypto-js";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const DES_KEY = "38346591";

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  let builtUrl = "";

  try {
    const { query, type } = await req.json();

    const params = new URLSearchParams({
      _format: "json",
      _marker: "0",
      api_version: "4",
      ctx: "web6dot0",
    });

    switch (type) {
      case 'home':
        params.append('__call', 'webapi.getLaunchData');
        break;

      case 'search':
        // ✅ CHANGED TO 'autocomplete.get'
        // This returns categorized data { songs:..., albums:..., artists:... }
        // AND it accepts 'query' correctly.
        params.append('__call', 'autocomplete.get');
        params.append('query', query); 
        break;

      case 'song_details':
        params.append('__call', 'song.getDetails');
        params.append('pids', query);
        break;

      case 'album_details':
        params.append('__call', 'content.getAlbumDetails');
        params.append('albumid', query);
        break;

      case 'playlist_details':
        params.append('__call', 'playlist.getDetails');
        params.append('listid', query);
        break;

      case 'artist_details':
        params.append('__call', 'artist.getArtistPageDetails');
        params.append('artistId', query);
        params.append('n', '50');
        params.append('p', '1');
        break;

      case 'lyrics':
        params.append('__call', 'lyrics.getLyrics');
        params.append('lyrics_id', query);
        break;
        
      case 'show_details': // ✅ Fixes the "show_details" 400 error
        params.append('__call', 'show.getHomePage');
        params.append('show_id', query);
        break;

      case 'podcasts': // ✅ Fixes the "podcasts" error if you use that type too
        params.append('__call', 'content.getAlbums');
        params.append('api_version', '4');
        params.append('n', '20');
        params.append('p', '1');
        break;  
    }

    builtUrl = `https://www.jiosaavn.com/api.php?${params.toString()}`;
    console.log(`[${type}] Generated URL: ${builtUrl}`);

    const response = await fetch(builtUrl);
    
    // Handle potential non-JSON response
    const textData = await response.text();
    let data;
    try {
      data = JSON.parse(textData);
    } catch(e) {
      // Sometimes autocomplete returns valid JSON but with trailing specific format, 
      // but usually standard fetch handles it. If this fails, it's a raw error.
      throw new Error(`Invalid JSON received: ${textData.substring(0, 50)}...`);
    }

    if (data.error) {
       throw new Error(`JioSaavn API Error: ${JSON.stringify(data.error)}`);
    }

    // Process Data (Decryption)
    if (type === 'song_details') {
      data = processSongs(data.songs || data);
    } else if (type === 'album_details' || type === 'playlist_details') {
      if (data.list) data.list = processSongs(data.list);
    } else if (type === 'artist_details') {
      if (data.topSongs) data.topSongs = processSongs(data.topSongs);
    } 
    // ✅ Process Autocomplete/Search Results
    else if (type === 'search') {
      // Autocomplete returns keys like 'songs', 'albums'. We process songs if present.
      if (data.songs && data.songs.data) {
        data.songs.data = processSongs(data.songs.data);
      }
    }

    return new Response(JSON.stringify(data), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  } catch (error) {
    return new Response(JSON.stringify({ 
      error: error.message,
      debug_attempted_url: builtUrl 
    }), {
      status: 400,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});

// --- HELPER FUNCTIONS ---
function processSongs(songs: any) {
  if (!songs) return [];
  if (!Array.isArray(songs)) {
    // Handle edge case where single object is returned
    const keys = Object.keys(songs);
    if (keys.length > 0 && songs[keys[0]].more_info) {
       return [formatSong(songs[keys[0]])];
    }
    return [];
  }
  return songs.map((song) => formatSong(song));
}

function formatSong(song: any) {
  if (song.more_info && song.more_info.encrypted_media_url) {
    const encrypted = song.more_info.encrypted_media_url;
    const decrypted = decryptUrl(encrypted);
    song.media_url = decrypted.replace("_96", "_320"); 
  }
  return song;
}

function decryptUrl(encryptedText: string) {
  if (!encryptedText) return "";
  const keyHex = CryptoJS.enc.Utf8.parse(DES_KEY);
  const decrypted = CryptoJS.DES.decrypt(
    { ciphertext: CryptoJS.enc.Base64.parse(encryptedText) },
    keyHex,
    { mode: CryptoJS.mode.ECB, padding: CryptoJS.pad.Pkcs7 }
  );
  return decrypted.toString(CryptoJS.enc.Utf8);
}
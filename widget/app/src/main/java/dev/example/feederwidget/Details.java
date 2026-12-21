package dev.example.feederwidget;
import java.io.*;
import java.util.*;
import java.net.*;
import java.time.*;
import java.time.format.DateTimeFormatter;
import android.graphics.*;
import android.content.Context;
import org.json.JSONObject;

final class Details {
    private static final String DIR="/data/misc/nyheter/";
    static Map<String,String[]> read() {
        Map<String,String[]> result=new HashMap<>();
        File index=new File(DIR+"headlines");
        long old=index.lastModified();
        try {
            try(FileOutputStream signal=new FileOutputStream(DIR+"request")) { signal.write(1); }
            for(int i=0;i<10 && old==index.lastModified();i++) Thread.sleep(35);
            DateTimeFormatter fmt=DateTimeFormatter.ofPattern("d MMM · HH:mm",Locale.forLanguageTag("sv-SE")).withZone(ZoneId.systemDefault());
            for(int attempt=0;attempt<4;attempt++) {
                try(BufferedReader reader=new BufferedReader(new FileReader(index))) {
                    String line;
                    while((line=reader.readLine())!=null) {
                        if(line.equals("END")) return result;
                        JSONObject obj=new JSONObject(line);
                        String meta=obj.optString("source","");
                        try {meta+="   ·   "+fmt.format(Instant.parse(obj.getString("date")));} catch(Exception ignored) {}
                        result.put(obj.getString("id"),new String[]{meta,obj.optString("image","")});
                    }
                }
                Thread.sleep(40);
            }
        } catch(Exception e) {android.util.Log.w("Nyheter","Metadata unavailable",e);}
        return result;
    }
    static Bitmap thumb(Context context,String id,String url,boolean download) {
        if(!url.startsWith("https://") || !id.matches("[0-9]+")) return null;
        File cache=new File(context.getCacheDir(),"news");
        cache.mkdirs();
        File file=new File(cache,id+"_"+Integer.toHexString(url.hashCode())+".png");
        if(file.isFile())return BitmapFactory.decodeFile(file.getPath());
        if(!download)return null;
        HttpURLConnection conn=null;
        try {
            URL u=new URL(url);
            // Only fetch the current feeds' public image hosts. Never follow off-site redirects.
            if(!u.getHost().matches("(?i)([a-z0-9-]+[.])*(bonniernews[.]se|vgc[.]no|euronews[.]com|guim[.]co[.]uk|arstechnica[.]net|svt[.]se|svtstatic[.]se|bbc[.]co[.]uk|bbci[.]co[.]uk|bbc[.]com|dw[.]com|nytimes[.]com|nyt[.]com|npr[.]org|thelocal[.]com|thelocal[.]se|aftonbladet[.]se|dn[.]se)") || u.getPort()!=-1) return null;
            conn=(HttpURLConnection)u.openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(1800); conn.setReadTimeout(1800);
            if(conn.getResponseCode()!=200 || conn.getContentLength()>1400000)return null;
            ByteArrayOutputStream data=new ByteArrayOutputStream();
            try(InputStream s=conn.getInputStream()){
                byte[] block=new byte[8192]; int n;
                while((n=s.read(block))!=-1) {
                    if(data.size()+n>1400000)return null;
                    data.write(block,0,n);
                }
            }
            byte[] raw=data.toByteArray();
            BitmapFactory.Options opts=new BitmapFactory.Options();
            opts.inJustDecodeBounds=true;
            BitmapFactory.decodeByteArray(raw,0,raw.length,opts);
            if(opts.outWidth<40 || opts.outHeight<40 || opts.outWidth>12000 || opts.outHeight>12000)return null;
            opts.inJustDecodeBounds=false;
            opts.inSampleSize=1;
            while(Math.max(opts.outWidth,opts.outHeight)/opts.inSampleSize>512) opts.inSampleSize*=2;
            Bitmap src=BitmapFactory.decodeByteArray(raw,0,raw.length,opts);
            if(src==null)return null;
            Bitmap result=Bitmap.createBitmap(132,118,Bitmap.Config.ARGB_8888);
            Canvas canvas=new Canvas(result);
            Paint paint=new Paint(Paint.ANTI_ALIAS_FLAG|Paint.FILTER_BITMAP_FLAG);
            BitmapShader shader=new BitmapShader(src,Shader.TileMode.CLAMP,Shader.TileMode.CLAMP);
            Matrix m=new Matrix(); float scale=Math.max(132f/src.getWidth(),118f/src.getHeight());
            m.setScale(scale,scale);m.postTranslate((132-src.getWidth()*scale)/2,(118-src.getHeight()*scale)/2);
            shader.setLocalMatrix(m);paint.setShader(shader);canvas.drawRoundRect(0,0,132,118,17,17,paint);
            File tmp=File.createTempFile("img",".tmp",cache);
            try(FileOutputStream stream=new FileOutputStream(tmp)){result.compress(Bitmap.CompressFormat.PNG,100,stream);}
            tmp.renameTo(file);
            return result;
        }catch(IOException|RuntimeException e){return null;}
        finally{if(conn!=null)conn.disconnect();}
    }
}

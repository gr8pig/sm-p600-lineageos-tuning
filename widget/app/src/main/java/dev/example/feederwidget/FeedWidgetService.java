package dev.example.feederwidget;

import android.content.Context;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.widget.RemoteViews;
import android.widget.RemoteViewsService;
import java.util.ArrayList;
import java.util.List;

public class FeedWidgetService extends RemoteViewsService {
    @Override public RemoteViewsFactory onGetViewFactory(Intent intent) { return new Factory(getApplicationContext()); }

    static class Factory implements RemoteViewsFactory {
        final Context c; volatile List<String[]> rows = new ArrayList<>();
        Factory(Context c) { this.c = c; }
        public void onCreate() {}
        public void onDestroy() { rows = new ArrayList<>(); }
        public void onDataSetChanged() {
            java.util.Map<String,String[]> info=Details.read();
            java.io.File[] files=new java.io.File(c.getCacheDir(),"news").listFiles();
            if(files!=null) for(java.io.File file:files) if(!info.containsKey(file.getName().split("_")[0])) file.delete();
            List<String[]> next = new ArrayList<>();
            try (Cursor cur = c.getContentResolver().query(Uri.parse("content://com.nononsenseapps.feeder.rssprovider/articles"), null, null, null, null)) {
                if (cur == null) return;
                int id = cur.getColumnIndexOrThrow("id"), t = cur.getColumnIndex("title"), x = cur.getColumnIndex("text");
                while (next.size() < 60 && cur.moveToNext()) {
                    String title = clean(cur.getString(t));
                    String desc = clean(cur.getString(x));
                    if (title.isEmpty()) continue;
                    if (desc.equalsIgnoreCase(title) || desc.startsWith(title + "…")) desc = "";
                    String key=cur.getString(id);
                    String[] extra=info.getOrDefault(key,new String[]{"",""});
                    next.add(new String[]{title, desc, key, extra[0], extra[1]});
                }
                rows = next;
                java.util.concurrent.ExecutorService pool=java.util.concurrent.Executors.newFixedThreadPool(3);
                for(String[] row:next.subList(0,Math.min(7,next.size())))pool.execute(()->Details.thumb(c,row[2],row[4],true));
                pool.shutdown();
                try {pool.awaitTermination(2600,java.util.concurrent.TimeUnit.MILLISECONDS);} catch(InterruptedException e){Thread.currentThread().interrupt();}
            } catch (RuntimeException e) {
                android.util.Log.w("FeederWidget", "Could not reload articles", e);
            }
        }
        private String clean(String value) {
            if (value == null) return "";
            return value.substring(0, Math.min(500, value.length())).replaceAll("[\\s ]+", " ").trim();
        }
        public int getCount() { return rows.size(); }
        public RemoteViews getViewAt(int i) {
            RemoteViews rv = new RemoteViews(c.getPackageName(), R.layout.item);
            List<String[]> snapshot = rows;
            if (i < 0 || i >= snapshot.size()) return null;
            String[] r = snapshot.get(i);
            rv.setTextViewText(R.id.title, r[0]);
            rv.setTextViewText(R.id.meta,r[3]);
            rv.setViewVisibility(R.id.meta,r[3].isEmpty()?8:0);
            android.graphics.Bitmap thumb=Details.thumb(c,r[2],r[4],i>=7 && i<24);
            rv.setImageViewBitmap(R.id.thumb,thumb);
            rv.setViewVisibility(R.id.thumb,thumb==null?8:0);
            String s = r[1] == null ? "" : r[1].trim();
            rv.setTextViewText(R.id.text, s);
            rv.setViewVisibility(R.id.text, s.isEmpty() ? android.view.View.GONE : android.view.View.VISIBLE);
            rv.setOnClickFillInIntent(R.id.item, new Intent().setData(Uri.parse("https://feederapp.nononsenseapps.com/article/" + r[2])));
            return rv;
        }
        public RemoteViews getLoadingView() { return null; }
        public int getViewTypeCount() { return 1; }
        public long getItemId(int i) { return i; }
        public boolean hasStableIds() { return false; }
    }
}

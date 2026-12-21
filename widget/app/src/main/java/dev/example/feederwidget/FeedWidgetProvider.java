package dev.example.feederwidget;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.*;
import android.net.Uri;
import android.widget.RemoteViews;

public class FeedWidgetProvider extends AppWidgetProvider {
    static final String REFRESH = "dev.example.feederwidget.REFRESH";

    @Override public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        for (int id : ids) {
            RemoteViews rv = new RemoteViews(c.getPackageName(), R.layout.widget);
            Intent svc = new Intent(c, FeedWidgetService.class).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id);
            svc.setData(Uri.parse(svc.toUri(Intent.URI_INTENT_SCHEME)));
            rv.setRemoteAdapter(R.id.list, svc);
            rv.setEmptyView(R.id.list, R.id.empty);
            Intent launch = c.getPackageManager().getLaunchIntentForPackage("com.nononsenseapps.feeder");
            if (launch != null) {
                PendingIntent open = PendingIntent.getActivity(c, 0, launch, PendingIntent.FLAG_IMMUTABLE);
                rv.setOnClickPendingIntent(R.id.header, open);
                Intent article = new Intent(Intent.ACTION_VIEW)
                        .setClassName("com.nononsenseapps.feeder", "com.nononsenseapps.feeder.ui.MainActivity")
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                rv.setPendingIntentTemplate(R.id.list, PendingIntent.getActivity(c, id, article,
                        PendingIntent.FLAG_MUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
            }
            Intent r = new Intent(c, FeedWidgetProvider.class).setAction(REFRESH);
            rv.setOnClickPendingIntent(R.id.refresh, PendingIntent.getBroadcast(c, 1, r, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
            m.updateAppWidget(id, rv);
            m.notifyAppWidgetViewDataChanged(id, R.id.list);
        }
    }

    @Override public void onReceive(Context c, Intent i) {
        super.onReceive(c, i);
        if (REFRESH.equals(i.getAction())) {
            AppWidgetManager m = AppWidgetManager.getInstance(c);
            m.notifyAppWidgetViewDataChanged(m.getAppWidgetIds(new ComponentName(c, FeedWidgetProvider.class)), R.id.list);
        }
    }
}

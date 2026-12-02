package app.meucalebe.demo;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.View;
import android.view.Window;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.HashMap;

/**
 * Meu Calebe (demonstração): abre a demonstração que vem dentro do app (pasta assets).
 * As páginas são servidas por um endereço https interno do Android, para que o app as trate como
 * seguras (o login usa a criptografia do navegador) e guarde os dados no próprio celular.
 */
public class MainActivity extends Activity {
    private static final String HOST = "appassets.androidplatform.net";
    private static final String INICIO = "https://" + HOST + "/index.html";
    private WebView web;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Window janela = getWindow();
        janela.setStatusBarColor(Color.parseColor("#F6F8F7"));
        janela.setNavigationBarColor(Color.parseColor("#FFFFFF"));
        janela.getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR | View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);

        web = new WebView(this);
        web.setBackgroundColor(Color.parseColor("#F6F8F7"));
        setContentView(web);

        WebSettings ajustes = web.getSettings();
        ajustes.setJavaScriptEnabled(true);
        ajustes.setDomStorageEnabled(true);      // dados da demonstração salvos no celular
        ajustes.setAllowFileAccess(false);
        ajustes.setAllowContentAccess(false);
        ajustes.setUserAgentString(ajustes.getUserAgentString() + " MeuCalebeApp/1.0");

        web.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest pedido) {
                Uri endereco = pedido.getUrl();
                if (!HOST.equals(endereco.getHost())) return null;   // internet normal (fonte do texto)
                String caminho = endereco.getPath();
                if (caminho == null || caminho.equals("/")) caminho = "/index.html";
                try {
                    InputStream arquivo = getAssets().open(caminho.substring(1));
                    return new WebResourceResponse(tipo(caminho), "UTF-8", arquivo);
                } catch (IOException e) {
                    return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
                            new HashMap<String, String>(), new ByteArrayInputStream(new byte[0]));
                }
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest pedido) {
                Uri endereco = pedido.getUrl();
                if (HOST.equals(endereco.getHost())) return false;   // telas do próprio app
                abrirFora(endereco);                                 // WhatsApp, Google Agenda, outros links
                return true;
            }
        });

        if (savedInstanceState != null) web.restoreState(savedInstanceState);
        else web.loadUrl(INICIO);
    }

    private static String tipo(String caminho) {
        if (caminho.endsWith(".html")) return "text/html";
        if (caminho.endsWith(".png")) return "image/png";
        if (caminho.endsWith(".js")) return "application/javascript";
        if (caminho.endsWith(".css")) return "text/css";
        return "application/octet-stream";
    }

    private void abrirFora(Uri endereco) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, endereco));
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, "Nenhum aplicativo para abrir este link.", Toast.LENGTH_SHORT).show();
        }
    }

    @Override
    protected void onSaveInstanceState(Bundle estado) {
        super.onSaveInstanceState(estado);
        web.saveState(estado);
    }

    @Override
    public void onBackPressed() {
        // Voltar: fecha a janela aberta ou volta ao Início; no Início, sai do app.
        web.evaluateJavascript(
                "(function(){try{return !!(window.mcVoltar&&mcVoltar())}catch(e){return false}})()",
                valor -> { if (!"true".equals(valor)) MainActivity.super.onBackPressed(); });
    }

    @Override
    protected void onDestroy() {
        if (web != null) web.destroy();
        super.onDestroy();
    }
}

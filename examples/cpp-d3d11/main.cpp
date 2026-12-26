// A small game drawn through an exported look, in C++ with Direct3D 11. No libraries beyond Windows itself.
//   build:  clang++ -std=c++20 -O2 main.cpp -o demo.exe        (or: cl /std:c++20 /O2 /EHsc main.cpp /Fe:demo.exe)
//   run:    demo.exe [look folder] [--shot picture.png]
// What your own game needs is the struct Look and the two calls to Look::pass near the end.
#define NOMINMAX
#include <windows.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include <wincodec.h>
#include <wrl/client.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <regex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>
#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "d3dcompiler.lib")
#pragma comment(lib, "windowscodecs.lib")
#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "user32.lib")
using Microsoft::WRL::ComPtr;
namespace fs = std::filesystem;

static void ok(HRESULT hr, const char* what) {
    if (FAILED(hr)) { char s[200]; snprintf(s, sizeof s, "%s failed (0x%08lx)", what, static_cast<unsigned long>(hr)); throw std::runtime_error(s); }
}
static std::string read_text(const fs::path& p) {
    std::ifstream f(p, std::ios::binary); if (!f) throw std::runtime_error("Cannot read " + p.string());
    std::stringstream s; s << f.rdbuf(); return s.str();
}
static ComPtr<ID3DBlob> compile(const std::string& code, const char* entry, const char* target) {
    ComPtr<ID3DBlob> out, err;
    if (FAILED(D3DCompile(code.data(), code.size(), nullptr, nullptr, nullptr, entry, target, D3DCOMPILE_OPTIMIZATION_LEVEL3, 0, &out, &err)))
        throw std::runtime_error(err ? static_cast<const char*>(err->GetBufferPointer()) : "The shader did not compile");
    return out;
}

struct Target {
    ComPtr<ID3D11Texture2D> tex; ComPtr<ID3D11RenderTargetView> rtv; ComPtr<ID3D11ShaderResourceView> srv; UINT w = 0, h = 0;
    void make(ID3D11Device* d, UINT width, UINT height) {
        w = width; h = height;
        D3D11_TEXTURE2D_DESC t{ w, h, 1, 1, DXGI_FORMAT_R8G8B8A8_UNORM, { 1, 0 }, D3D11_USAGE_DEFAULT, D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE, 0, 0 };
        ok(d->CreateTexture2D(&t, nullptr, &tex), "CreateTexture2D");
        ok(d->CreateRenderTargetView(tex.Get(), nullptr, &rtv), "CreateRenderTargetView");
        ok(d->CreateShaderResourceView(tex.Get(), nullptr, &srv), "CreateShaderResourceView");
    }
};

/// An exported look: crt.hlsl, its four pictures, and the picture between the passes.
struct Look {
    struct Constants { float width, height, field, mask_amount; };
    ComPtr<ID3D11VertexShader> vs; ComPtr<ID3D11PixelShader> tape, tube; ComPtr<ID3D11Buffer> cb; ComPtr<ID3D11SamplerState> sampler;
    ComPtr<ID3D11ShaderResourceView> data[4]; Target between; double field_rate = 59.94, aspect = 4.0 / 3.0;

    void load(ID3D11Device* d, IWICImagingFactory* wic, const fs::path& dir) {
        const std::string json = read_text(dir / "look.json"), code = read_text(dir / "crt.hlsl");
        auto number = [&](const char* key) { std::smatch m; if (!std::regex_search(json, m, std::regex("\"" + std::string(key) + "\":\\s*([-0-9.eE+]+)"))) throw std::runtime_error(std::string("look.json has no ") + key); return std::stod(m[1]); };
        field_rate = number("field_rate"); aspect = number("aspect"); between.make(d, 768, static_cast<UINT>(number("rows")));
        auto b = compile(code, "vs", "vs_5_0"); ok(d->CreateVertexShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &vs), "vs");
        b = compile(code, "ps_tape", "ps_5_0"); ok(d->CreatePixelShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &tape), "ps_tape");
        b = compile(code, "ps_tube", "ps_5_0"); ok(d->CreatePixelShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &tube), "ps_tube");
        D3D11_BUFFER_DESC c{ sizeof(Constants), D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0, 0, 0 }; ok(d->CreateBuffer(&c, nullptr, &cb), "CreateBuffer");
        D3D11_SAMPLER_DESC s{}; s.Filter = D3D11_FILTER_MIN_MAG_MIP_LINEAR; s.AddressU = s.AddressV = s.AddressW = D3D11_TEXTURE_ADDRESS_CLAMP; s.MaxLOD = D3D11_FLOAT32_MAX; ok(d->CreateSamplerState(&s, &sampler), "CreateSamplerState");
        const wchar_t* names[4] = { L"noise.png", L"lines.png", L"warp.png", L"tint.png" };
        for (int i = 0; i < 4; i++) {
            ComPtr<IWICBitmapDecoder> dec; ComPtr<IWICBitmapFrameDecode> frame; ComPtr<IWICBitmapSource> rgba; UINT w, h;
            ok(wic->CreateDecoderFromFilename((dir / names[i]).c_str(), nullptr, GENERIC_READ, WICDecodeMetadataCacheOnDemand, &dec), "Opening a data picture");
            ok(dec->GetFrame(0, &frame), "GetFrame"); ok(WICConvertBitmapSource(GUID_WICPixelFormat32bppRGBA, frame.Get(), &rgba), "WICConvertBitmapSource"); rgba->GetSize(&w, &h);
            std::vector<BYTE> px(size_t(w) * h * 4); ok(rgba->CopyPixels(nullptr, w * 4, static_cast<UINT>(px.size()), px.data()), "CopyPixels");
            // Plain UNORM: these are numbers, not colors.
            D3D11_TEXTURE2D_DESC t{ w, h, 1, 1, DXGI_FORMAT_R8G8B8A8_UNORM, { 1, 0 }, D3D11_USAGE_IMMUTABLE, D3D11_BIND_SHADER_RESOURCE, 0, 0 }; D3D11_SUBRESOURCE_DATA in{ px.data(), w * 4, 0 };
            ComPtr<ID3D11Texture2D> tex; ok(d->CreateTexture2D(&t, &in, &tex), "CreateTexture2D"); ok(d->CreateShaderResourceView(tex.Get(), nullptr, &data[i]), "CreateShaderResourceView");
        }
    }
    void pass(ID3D11DeviceContext* c, bool is_tube, ID3D11ShaderResourceView* from, ID3D11RenderTargetView* to, D3D11_VIEWPORT at, double seconds, float mask_amount) {
        const Constants k{ at.Width, at.Height, static_cast<float>(std::floor(seconds * field_rate)), mask_amount }; c->UpdateSubresource(cb.Get(), 0, nullptr, &k, 0, 0);
        c->OMSetRenderTargets(1, &to, nullptr); c->RSSetViewports(1, &at); c->IASetInputLayout(nullptr); c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
        ID3D11ShaderResourceView* r[5] = { from, data[0].Get(), data[1].Get(), data[2].Get(), data[3].Get() };
        c->VSSetShader(vs.Get(), nullptr, 0); c->PSSetShader(is_tube ? tube.Get() : tape.Get(), nullptr, 0); c->PSSetShaderResources(0, 5, r); c->PSSetSamplers(0, 1, sampler.GetAddressOf()); c->PSSetConstantBuffers(0, 1, cb.GetAddressOf());
        c->Draw(3, 0); ID3D11ShaderResourceView* none[5] = {}; c->PSSetShaderResources(0, 5, none);
    }
};

// ---------- The game: bat, ball and bricks ----------
struct Rect { float x, y, w, h, r, g, b, a; };
struct Game {
    float bat = 480, x = 480, y = 500, vx = 260, vy = -330; bool brick[40]; int left = 0;
    Game() { fill(); }
    void fill() { std::fill(std::begin(brick), std::end(brick), true); left = 40; }
    void step(float dt, float move) {
        bat = std::clamp(bat + move * 620 * dt, 80.0f, 880.0f); x += vx * dt; y += vy * dt;
        if (x < 34 || x > 926) { vx = x < 34 ? std::abs(vx) : -std::abs(vx); } if (y < 34) vy = std::abs(vy);
        if (vy > 0 && y > 630 && y < 660 && std::abs(x - bat) < 80) { vy = -std::abs(vy); vx = (x - bat) * 6; }
        if (y > 740) { x = bat; y = 600; vy = -330; vx = 200; }
        for (int i = 0; i < 40; i++) { const float bx = 48.0f + static_cast<float>(i % 8) * 110, by = 90.0f + static_cast<float>(i / 8) * 42; if (brick[i] && x > bx - 8 && x < bx + 102 && y > by - 8 && y < by + 38) { brick[i] = false; vy = -vy; if (--left == 0) fill(); break; } }
    }
    std::vector<Rect> draw() const {
        std::vector<Rect> o{ { 0, 0, 960, 720, .07f, .09f, .22f, 1 }, { 0, 0, 960, 24, .75f, .77f, .8f, 1 }, { 0, 0, 24, 720, .75f, .77f, .8f, 1 }, { 936, 0, 24, 720, .75f, .77f, .8f, 1 } };
        const float c[5][3] = { { .85f, .2f, .2f }, { .9f, .55f, .15f }, { .9f, .85f, .2f }, { .2f, .7f, .3f }, { .25f, .45f, .9f } };
        for (int i = 0; i < 40; i++) if (brick[i]) o.push_back({ 48.0f + static_cast<float>(i % 8) * 110, 90.0f + static_cast<float>(i / 8) * 42, 94, 30, c[i / 8][0], c[i / 8][1], c[i / 8][2], 1 });
        o.push_back({ bat - 70, 645, 140, 18, .95f, .95f, .95f, 1 }); o.push_back({ x - 9, y - 9, 18, 18, 1, 1, 1, 1 }); return o;
    }
};
static const char* RECTS = "struct R { float4 at, color; }; cbuffer C : register(b0) { R r[64]; }; struct V { float4 p : SV_Position; float4 c : COLOR; };"
    "V vs(uint i : SV_VertexID, uint k : SV_InstanceID) { V o; float2 q = float2(i == 1 || i == 2 || i == 4, i == 2 || i == 4 || i == 5); float2 p = (r[k].at.xy + q * r[k].at.zw) / float2(960, 720); o.p = float4(p.x * 2 - 1, 1 - p.y * 2, 0, 1); o.c = r[k].color; return o; }"
    "float4 ps(V v) : SV_Target { return v.c; }";

static LRESULT CALLBACK on_message(HWND w, UINT m, WPARAM a, LPARAM b) { if (m == WM_DESTROY) { PostQuitMessage(0); return 0; } return DefWindowProcW(w, m, a, b); }

static void save(ID3D11Device* d, ID3D11DeviceContext* c, IWICImagingFactory* wic, ID3D11Texture2D* t, const fs::path& to) {
    D3D11_TEXTURE2D_DESC k; t->GetDesc(&k); k.Usage = D3D11_USAGE_STAGING; k.BindFlags = 0; k.CPUAccessFlags = D3D11_CPU_ACCESS_READ; k.MiscFlags = 0; ComPtr<ID3D11Texture2D> s; ok(d->CreateTexture2D(&k, nullptr, &s), "CreateTexture2D"); c->CopyResource(s.Get(), t);
    D3D11_MAPPED_SUBRESOURCE m; ok(c->Map(s.Get(), 0, D3D11_MAP_READ, 0, &m), "Map"); ComPtr<IWICBitmap> bmp; ok(wic->CreateBitmapFromMemory(k.Width, k.Height, GUID_WICPixelFormat32bppRGBA, m.RowPitch, m.RowPitch * k.Height, static_cast<BYTE*>(m.pData), &bmp), "CreateBitmapFromMemory"); c->Unmap(s.Get(), 0);
    ComPtr<IWICStream> f; ok(wic->CreateStream(&f), "CreateStream"); ok(f->InitializeFromFilename(to.c_str(), GENERIC_WRITE), "Writing the picture"); ComPtr<IWICBitmapEncoder> e; ok(wic->CreateEncoder(GUID_ContainerFormatPng, nullptr, &e), "CreateEncoder"); ok(e->Initialize(f.Get(), WICBitmapEncoderNoCache), "Initialize");
    ComPtr<IWICBitmapFrameEncode> fr; ok(e->CreateNewFrame(&fr, nullptr), "CreateNewFrame"); ok(fr->Initialize(nullptr), "Initialize"); WICPixelFormatGUID pf = GUID_WICPixelFormat24bppBGR; fr->SetSize(k.Width, k.Height); fr->SetPixelFormat(&pf); ComPtr<IWICBitmapSource> rgb; ok(WICConvertBitmapSource(pf, bmp.Get(), &rgb), "WICConvertBitmapSource"); ok(fr->WriteSource(rgb.Get(), nullptr), "WriteSource"); ok(fr->Commit(), "Commit"); ok(e->Commit(), "Commit");
}

static int run(int argc, char** argv) {
    fs::path look_dir = fs::absolute(argv[0]).parent_path() / "../looks/rental-tape", shot; for (int i = 1; i < argc; i++) { if (std::string(argv[i]) == "--shot" && i + 1 < argc) shot = argv[++i]; else look_dir = argv[i]; }
    ok(CoInitializeEx(nullptr, COINIT_MULTITHREADED), "CoInitializeEx"); SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    WNDCLASSW wc{}; wc.lpfnWndProc = on_message; wc.hInstance = GetModuleHandleW(nullptr); wc.lpszClassName = L"crt"; wc.hCursor = LoadCursorW(nullptr, MAKEINTRESOURCEW(32512)); RegisterClassW(&wc);
    RECT want{ 0, 0, 1440, 1080 }; AdjustWindowRect(&want, WS_OVERLAPPEDWINDOW, FALSE); HWND win = CreateWindowW(L"crt", L"Bat and ball, on tape", WS_OVERLAPPEDWINDOW | (shot.empty() ? WS_VISIBLE : 0), CW_USEDEFAULT, CW_USEDEFAULT, want.right - want.left, want.bottom - want.top, nullptr, nullptr, wc.hInstance, nullptr);
    DXGI_SWAP_CHAIN_DESC sd{}; sd.BufferCount = 2; sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM; sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT; sd.OutputWindow = win; sd.SampleDesc.Count = 1; sd.Windowed = TRUE; sd.SwapEffect = DXGI_SWAP_EFFECT_FLIP_DISCARD;
    ComPtr<IDXGISwapChain> swap; ComPtr<ID3D11Device> d; ComPtr<ID3D11DeviceContext> c; ok(D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0, nullptr, 0, D3D11_SDK_VERSION, &sd, &swap, &d, nullptr, &c), "Starting Direct3D 11");
    ComPtr<IWICImagingFactory> wic; ok(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&wic)), "WIC");

    Look look; look.load(d.Get(), wic.Get(), look_dir); Target picture; picture.make(d.Get(), 960, 720); Target still; if (!shot.empty()) still.make(d.Get(), 1440, 1080);
    ComPtr<ID3D11VertexShader> vs; ComPtr<ID3D11PixelShader> ps; auto b = compile(RECTS, "vs", "vs_5_0"); ok(d->CreateVertexShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &vs), "vs"); b = compile(RECTS, "ps", "ps_5_0"); ok(d->CreatePixelShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &ps), "ps");
    D3D11_BUFFER_DESC bd{ sizeof(Rect) * 64, D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0, 0, 0 }; ComPtr<ID3D11Buffer> rects; ok(d->CreateBuffer(&bd, nullptr, &rects), "CreateBuffer");
    D3D11_RASTERIZER_DESC rd{}; rd.FillMode = D3D11_FILL_SOLID; rd.CullMode = D3D11_CULL_NONE; rd.DepthClipEnable = TRUE; ComPtr<ID3D11RasterizerState> rs; ok(d->CreateRasterizerState(&rd, &rs), "CreateRasterizerState"); c->RSSetState(rs.Get());

    Game game; double t = 0; LARGE_INTEGER f, last; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&last); ComPtr<ID3D11RenderTargetView> back; UINT bw = 0, bh = 0;
    for (int frame = 0;; frame++) {
        MSG m; while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) { if (m.message == WM_QUIT) return 0; TranslateMessage(&m); DispatchMessageW(&m); }
        LARGE_INTEGER now; QueryPerformanceCounter(&now); const double dt = shot.empty() ? std::min(static_cast<double>(now.QuadPart - last.QuadPart) / static_cast<double>(f.QuadPart), .05) : 1.0 / 60; last = now; t += dt;
        const bool keys = GetForegroundWindow() == win; const float move = keys ? static_cast<float>((GetAsyncKeyState(VK_RIGHT) < 0) - (GetAsyncKeyState(VK_LEFT) < 0)) : 0; game.step(static_cast<float>(dt), move);
        RECT rc; GetClientRect(win, &rc); const UINT w = std::max<LONG>(rc.right, 8), h = std::max<LONG>(rc.bottom, 8);
        if (w != bw || h != bh) { c->OMSetRenderTargets(0, nullptr, nullptr); back.Reset(); ok(swap->ResizeBuffers(0, w, h, DXGI_FORMAT_UNKNOWN, 0), "ResizeBuffers"); ComPtr<ID3D11Texture2D> bt; ok(swap->GetBuffer(0, IID_PPV_ARGS(&bt)), "GetBuffer"); ok(d->CreateRenderTargetView(bt.Get(), nullptr, &back), "CreateRenderTargetView"); bw = w; bh = h; }

        // 1. The game, drawn as it always was, but into a texture.
        auto list = game.draw(); const UINT count = static_cast<UINT>(std::min<size_t>(list.size(), 64)); list.resize(64); c->UpdateSubresource(rects.Get(), 0, nullptr, list.data(), 0, 0); const D3D11_VIEWPORT gv{ 0, 0, 960, 720, 0, 1 };
        c->OMSetRenderTargets(1, picture.rtv.GetAddressOf(), nullptr); c->RSSetViewports(1, &gv); c->IASetInputLayout(nullptr); c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST); c->VSSetShader(vs.Get(), nullptr, 0); c->VSSetConstantBuffers(0, 1, rects.GetAddressOf()); c->PSSetShader(ps.Get(), nullptr, 0); c->DrawInstanced(6, count, 0, 0);
        // 2. Through the tape.
        look.pass(c.Get(), false, picture.srv.Get(), look.between.rtv.Get(), { 0, 0, float(look.between.w), float(look.between.h), 0, 1 }, t, 0);
        // 3. On the tube, as large as fits.
        const float black[4] = { 0, 0, 0, 1 }; c->ClearRenderTargetView(back.Get(), black); const float pw = std::min(float(w), float(h * look.aspect)), ph = pw / float(look.aspect);
        look.pass(c.Get(), true, look.between.srv.Get(), back.Get(), { std::floor((w - pw) / 2), std::floor((h - ph) / 2), pw, ph, 0, 1 }, t, .5f);
        if (!shot.empty() && frame == 100) { look.pass(c.Get(), true, look.between.srv.Get(), still.rtv.Get(), { 0, 0, 1440, 1080, 0, 1 }, t, .5f); save(d.Get(), c.Get(), wic.Get(), still.tex.Get(), shot); return 0; }
        ok(swap->Present(shot.empty() ? 1 : 0, 0), "Present");
    }
}
int main(int argc, char** argv) { try { return run(argc, argv); } catch (const std::exception& e) { fprintf(stderr, "%s\n", e.what()); return 1; } }

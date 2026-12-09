using System;
using System.Collections.Generic;
using System.Windows;
using System.Windows.Media;

namespace AgySeasonsOverlay
{
    public class Particle
    {
        public double X;
        public double Y;
        public double Vx;
        public double Vy;
        public double Size;
        public double Depth;
        public double Angle;
        public double AngularVel;
        public double Phase;
        public double FlutterSpeed;
        public int ColorIdx;
        public int ShapeKind;
        public double BaseAlpha;
        public MatrixTransform Transform = new MatrixTransform();
    }

    public class SeasonCanvas : FrameworkElement
    {
        private readonly Random _rng = new Random();
        private readonly List<Particle> _particles = new List<Particle>();
        private readonly SeasonAssets _assets = new SeasonAssets();

        private string _season = "winter";
        private int _targetCount = 64;
        private double _masterOpacity = 0.75;
        private bool _bottomFrost = true;
        private double _globalTime = 0.0;
        private double _lastCanvasWidth = 0.0;
        private double _lastCanvasHeight = 0.0;

        public SeasonCanvas()
        {
            IsHitTestVisible = false;
        }

        public string ActiveSeason
        {
            get { return _season; }
        }

        public int ParticleCount
        {
            get { return _particles.Count; }
        }

        public Particle GetParticleSnapshot(int index)
        {
            return _particles[index];
        }

        protected override void OnRenderSizeChanged(SizeChangedInfo sizeInfo)
        {
            base.OnRenderSizeChanged(sizeInfo);
            double newW = ActualWidth;
            double newH = ActualHeight;
            if (newW > 20.0 && newH > 20.0 && _lastCanvasWidth > 20.0 && _lastCanvasHeight > 20.0)
            {
                double rx = Math.Abs(newW - _lastCanvasWidth) / _lastCanvasWidth;
                double ry = Math.Abs(newH - _lastCanvasHeight) / _lastCanvasHeight;
                if (rx > 0.12 || ry > 0.12)
                {
                    double sx = newW / _lastCanvasWidth;
                    double sy = newH / _lastCanvasHeight;
                    for (int i = 0; i < _particles.Count; i++)
                    {
                        _particles[i].X *= sx;
                        _particles[i].Y *= sy;
                    }
                }
            }
            if (newW > 20.0 && newH > 20.0)
            {
                _lastCanvasWidth = newW;
                _lastCanvasHeight = newH;
            }
        }

        public void Configure(string season, int count, double opacity, bool bottomFrost)
        {
            bool seasonChanged = !string.Equals(_season, season, StringComparison.OrdinalIgnoreCase);
            _season = season;
            _targetCount = Math.Max(4, count);
            _masterOpacity = Math.Max(0.1, Math.Min(1.0, opacity));
            _bottomFrost = bottomFrost;

            double w = ActualWidth > 20 ? ActualWidth : 900.0;
            double h = ActualHeight > 20 ? ActualHeight : 650.0;

            if (seasonChanged)
            {
                _particles.Clear();
            }

            while (_particles.Count < _targetCount)
            {
                _particles.Add(SpawnParticle(w, h, true));
            }
            if (_particles.Count > _targetCount)
            {
                _particles.RemoveRange(_targetCount, _particles.Count - _targetCount);
            }
        }

        private Particle SpawnParticle(double w, double h, bool randomY)
        {
            double depth = 0.45 + _rng.NextDouble() * 0.80;
            Particle p = new Particle();
            p.X = _rng.NextDouble() * w;
            p.Y = randomY ? (_rng.NextDouble() * h) : (-16.0 - _rng.NextDouble() * 26.0);
            p.Depth = depth;
            p.Phase = _rng.NextDouble() * Math.PI * 2.0;
            p.Angle = _rng.NextDouble() * 360.0;

            if (_season == "winter")
            {
                double roll = _rng.NextDouble();
                if (roll < 0.17)
                {
                    p.ShapeKind = 0;
                    p.Size = 0.68 + _rng.NextDouble() * 0.42;
                    p.Vx = (_rng.NextDouble() - 0.35) * 12.0;
                    p.Vy = 24.0 + _rng.NextDouble() * 18.0;
                    p.AngularVel = (_rng.NextDouble() > 0.5 ? 1.0 : -1.0) * (14.0 + _rng.NextDouble() * 18.0);
                    p.FlutterSpeed = 1.1 + _rng.NextDouble() * 0.9;
                    p.BaseAlpha = 0.72 + _rng.NextDouble() * 0.24;
                }
                else if (roll < 0.31)
                {
                    p.ShapeKind = 1;
                    p.Size = 0.60 + _rng.NextDouble() * 0.38;
                    p.Vx = (_rng.NextDouble() - 0.35) * 12.0;
                    p.Vy = 21.0 + _rng.NextDouble() * 16.0;
                    p.AngularVel = (_rng.NextDouble() > 0.5 ? 1.0 : -1.0) * (16.0 + _rng.NextDouble() * 20.0);
                    p.FlutterSpeed = 1.2 + _rng.NextDouble() * 0.9;
                    p.BaseAlpha = 0.68 + _rng.NextDouble() * 0.24;
                }
                else if (roll < 0.68)
                {
                    p.ShapeKind = 2;
                    p.Size = 1.7 + _rng.NextDouble() * 1.4;
                    p.Vx = (_rng.NextDouble() - 0.35) * 14.0;
                    p.Vy = (18.0 + _rng.NextDouble() * 20.0) * depth;
                    p.AngularVel = 0.0;
                    p.FlutterSpeed = 0.9 + _rng.NextDouble() * 1.1;
                    p.ColorIdx = _rng.Next(0, _assets.SnowDropBrushes.Length);
                    p.BaseAlpha = 0.55 + depth * 0.32;
                }
                else
                {
                    p.ShapeKind = 3;
                    p.Size = 0.8 + _rng.NextDouble() * 0.7;
                    p.Vx = (_rng.NextDouble() - 0.35) * 10.0;
                    p.Vy = 12.0 + _rng.NextDouble() * 14.0;
                    p.AngularVel = 0.0;
                    p.FlutterSpeed = 1.6 + _rng.NextDouble() * 1.4;
                    p.BaseAlpha = 0.38 + _rng.NextDouble() * 0.34;
                }
            }
            else if (_season == "spring")
            {
                double roll = _rng.NextDouble();
                if (roll < 0.80)
                {
                    p.ShapeKind = (roll < 0.45) ? 0 : 1;
                    p.Size = (0.74 + _rng.NextDouble() * 0.52) * depth;
                    p.Vx = 8.0 + _rng.NextDouble() * 18.0;
                    p.Vy = (22.0 + _rng.NextDouble() * 20.0) * depth;
                    p.AngularVel = (_rng.NextDouble() - 0.5) * 65.0;
                    p.FlutterSpeed = 1.8 + _rng.NextDouble() * 1.5;
                    p.ColorIdx = _rng.Next(0, _assets.SakuraBrushes.Length);
                    p.BaseAlpha = 0.58 + depth * 0.30;
                }
                else
                {
                    p.ShapeKind = 2;
                    p.Size = 1.2 + _rng.NextDouble() * 1.0;
                    p.Vx = 5.0 + _rng.NextDouble() * 10.0;
                    p.Vy = 13.0 + _rng.NextDouble() * 12.0;
                    p.AngularVel = 0.0;
                    p.FlutterSpeed = 1.5 + _rng.NextDouble() * 1.2;
                    p.BaseAlpha = 0.45 + _rng.NextDouble() * 0.30;
                }
            }
            else if (_season == "summer")
            {
                p.Y = _rng.NextDouble() * h;
                p.ShapeKind = 0;
                p.Size = (3.4 + _rng.NextDouble() * 4.2) * depth;
                p.Vx = (_rng.NextDouble() - 0.5) * 16.0;
                p.Vy = -6.0 - _rng.NextDouble() * 12.0;
                p.AngularVel = 0.0;
                p.FlutterSpeed = 0.95 + _rng.NextDouble() * 1.3;
                p.ColorIdx = _rng.Next(0, _assets.FireflyHaloBrushes.Length);
                p.BaseAlpha = 0.72 + _rng.NextDouble() * 0.24;
            }
            else
            {
                p.ShapeKind = (_rng.NextDouble() < 0.62) ? 0 : 1;
                p.Size = (0.78 + _rng.NextDouble() * 0.52) * depth;
                p.Vx = (_rng.NextDouble() - 0.35) * 16.0;
                p.Vy = (22.0 + _rng.NextDouble() * 22.0) * depth;
                p.AngularVel = (_rng.NextDouble() - 0.5) * 55.0;
                p.FlutterSpeed = 1.35 + _rng.NextDouble() * 1.2;
                p.ColorIdx = (p.ShapeKind == 1) ? 2 : _rng.Next(0, _assets.LeafBrushes.Length);
                p.BaseAlpha = 0.60 + depth * 0.28;
            }

            if (p.BaseAlpha > 1.0) p.BaseAlpha = 1.0;
            return p;
        }

        public void Step(double dt, double widthOverride, double heightOverride)
        {
            if (dt <= 0.0) return;
            if (dt > 0.05) dt = 0.05;

            _globalTime += dt;
            double gust = Math.Sin(_globalTime * 0.42) * 9.0 + Math.Sin(_globalTime * 0.17) * 4.5;

            double w = widthOverride > 20 ? widthOverride : (ActualWidth > 20 ? ActualWidth : 900.0);
            double h = heightOverride > 20 ? heightOverride : (ActualHeight > 20 ? ActualHeight : 650.0);

            for (int i = 0; i < _particles.Count; i++)
            {
                Particle p = _particles[i];
                p.Phase += dt * p.FlutterSpeed;

                if (_season == "winter")
                {
                    double breeze = gust * (0.45 + p.Depth * 0.5) + Math.Sin(p.Phase) * 11.0 * p.Depth;
                    p.X += (p.Vx + breeze) * dt;
                    p.Y += p.Vy * dt;
                    p.Angle += p.AngularVel * dt;
                }
                else if (_season == "spring")
                {
                    double sway = gust * 0.65 + Math.Sin(p.Phase) * 20.0 * p.Depth;
                    p.X += (p.Vx + sway) * dt;
                    p.Y += p.Vy * dt;
                    p.Angle += p.AngularVel * dt;
                }
                else if (_season == "summer")
                {
                    double wanderX = Math.Sin(p.Phase * 0.9) * 14.0;
                    double wanderY = Math.Cos(p.Phase * 0.7) * 9.0;
                    p.X += (p.Vx + wanderX) * dt;
                    p.Y += (p.Vy + wanderY) * dt;
                    if (p.Y < -14.0) p.Y = h + 12.0;
                    if (p.Y > h + 14.0) p.Y = -12.0;
                }
                else
                {
                    double pendulum = gust * 0.55 + Math.Sin(p.Phase) * 26.0 * p.Depth;
                    p.X += (p.Vx + pendulum) * dt;
                    p.Y += p.Vy * dt;
                    p.Angle = Math.Sin(p.Phase) * 34.0 + p.Phase * 12.0;
                }

                if (_season != "summer" && p.Y > h + 18.0)
                {
                    p.Y = -16.0;
                    p.X = _rng.NextDouble() * w;
                }
                if (p.X < -24.0) p.X = w + 18.0;
                if (p.X > w + 24.0) p.X = -18.0;
            }
        }

        protected override void OnRender(DrawingContext dc)
        {
            base.OnRender(dc);

            double w = ActualWidth;
            double h = ActualHeight;
            if (w <= 4.0 || h <= 4.0) return;

            if (_season == "winter" && _bottomFrost)
            {
                double bandH = Math.Min(18.0, h * 0.045);
                dc.PushOpacity(_masterOpacity);
                dc.DrawRectangle(_assets.FrostBandBrush, null, new Rect(0, h - bandH, w, bandH));
                dc.Pop();
            }

            for (int i = 0; i < _particles.Count; i++)
            {
                Particle p = _particles[i];

                if (_season == "winter")
                {
                    if (p.ShapeKind == 0)
                    {
                        double shimmer = 0.78 + 0.22 * Math.Sin(p.Phase * 1.4);
                        PushParticleTransform(dc, p, p.BaseAlpha * shimmer * _masterOpacity, p.Size, p.Size);
                        dc.DrawEllipse(_assets.SnowAuraBrush, null, new Point(0, 0), 9.5, 9.5);
                        dc.DrawGeometry(null, _assets.SnowCrystalPen, _assets.SnowCrystalGeo);
                        dc.Pop();
                        dc.Pop();
                    }
                    else if (p.ShapeKind == 1)
                    {
                        double shimmer = 0.78 + 0.22 * Math.Cos(p.Phase * 1.5);
                        PushParticleTransform(dc, p, p.BaseAlpha * shimmer * _masterOpacity, p.Size, p.Size);
                        dc.DrawEllipse(_assets.SnowAuraBrush, null, new Point(0, 0), 8.2, 8.2);
                        dc.DrawGeometry(_assets.SnowCrystalFillBrush, _assets.SnowStarPen, _assets.SnowStarGeo);
                        dc.Pop();
                        dc.Pop();
                    }
                    else if (p.ShapeKind == 2)
                    {
                        dc.PushOpacity(p.BaseAlpha * _masterOpacity);
                        dc.DrawEllipse(_assets.SnowDropBrushes[p.ColorIdx], null, new Point(p.X, p.Y), p.Size, p.Size);
                        dc.Pop();
                    }
                    else
                    {
                        double twinkle = 0.55 + 0.45 * Math.Sin(p.Phase * 2.1);
                        dc.PushOpacity(p.BaseAlpha * twinkle * _masterOpacity);
                        dc.DrawEllipse(_assets.SnowDustBrush, null, new Point(p.X, p.Y), p.Size, p.Size);
                        dc.Pop();
                    }
                }
                else if (_season == "summer")
                {
                    double pulse = 0.16 + 0.84 * Math.Pow(Math.Sin(p.Phase), 2.0);
                    double alpha = p.BaseAlpha * pulse * _masterOpacity;
                    double haloR = p.Size * 2.1;
                    double coreR = p.Size * 0.42;

                    dc.PushOpacity(alpha * 0.28);
                    dc.DrawEllipse(_assets.FireflyCoreBrush, null, new Point(p.X - p.Vx * 0.14, p.Y - p.Vy * 0.14), coreR * 0.85, coreR * 0.85);
                    dc.Pop();

                    dc.PushOpacity(alpha * 0.14);
                    dc.DrawEllipse(_assets.FireflyCoreBrush, null, new Point(p.X - p.Vx * 0.28, p.Y - p.Vy * 0.28), coreR * 0.65, coreR * 0.65);
                    dc.Pop();

                    dc.PushOpacity(alpha);
                    dc.DrawEllipse(_assets.FireflyHaloBrushes[p.ColorIdx], null, new Point(p.X, p.Y), haloR, haloR);
                    dc.DrawEllipse(_assets.FireflyCoreBrush, null, new Point(p.X, p.Y), coreR, coreR);
                    dc.Pop();
                }
                else if (_season == "spring")
                {
                    if (p.ShapeKind == 2)
                    {
                        double twinkle = 0.55 + 0.45 * Math.Sin(p.Phase * 1.8);
                        dc.PushOpacity(p.BaseAlpha * twinkle * _masterOpacity);
                        dc.DrawEllipse(_assets.SakuraMoteBrush, null, new Point(p.X, p.Y), p.Size * 1.5, p.Size * 1.5);
                        dc.Pop();
                    }
                    else
                    {
                        double flutterScaleY = 0.40 + 0.60 * Math.Abs(Math.Cos(p.Phase * 1.15));
                        StreamGeometry geo = (p.ShapeKind == 1) ? _assets.SakuraGeoB : _assets.SakuraGeoA;
                        PushParticleTransform(dc, p, p.BaseAlpha * _masterOpacity, p.Size, p.Size * flutterScaleY);
                        dc.DrawGeometry(_assets.SakuraBrushes[p.ColorIdx], _assets.SakuraEdgePen, geo);
                        dc.Pop();
                        dc.Pop();
                    }
                }
                else
                {
                    double flutterScaleY = 0.52 + 0.48 * Math.Abs(Math.Cos(p.Phase));
                    StreamGeometry geo = (p.ShapeKind == 1) ? _assets.GinkgoLeafGeo : _assets.MapleLeafGeo;
                    PushParticleTransform(dc, p, p.BaseAlpha * _masterOpacity, p.Size, p.Size * flutterScaleY);
                    dc.DrawGeometry(_assets.LeafBrushes[p.ColorIdx], _assets.LeafEdgePen, geo);
                    dc.Pop();
                    dc.Pop();
                }
            }
        }

        private static void PushParticleTransform(DrawingContext dc, Particle p, double alpha, double scaleX, double scaleY)
        {
            Matrix mat = Matrix.Identity;
            mat.Scale(scaleX, scaleY);
            mat.Rotate(p.Angle);
            mat.Translate(p.X, p.Y);
            p.Transform.Matrix = mat;

            dc.PushOpacity(alpha);
            dc.PushTransform(p.Transform);
        }
    }
}

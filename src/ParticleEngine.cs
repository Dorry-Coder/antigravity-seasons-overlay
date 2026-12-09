using System;
using System.Collections.Generic;
using System.IO;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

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

        private string _season = "winter";
        private int _targetCount = 64;
        private double _masterOpacity = 0.75;
        private bool _bottomFrost = true;
        private double _globalTime = 0.0;
        private double _lastCanvasWidth = 0.0;
        private double _lastCanvasHeight = 0.0;

        // Winter Snow resources (4 visual tiers)
        private readonly StreamGeometry _snowCrystalGeo;
        private readonly StreamGeometry _snowStarGeo;
        private readonly Pen _snowCrystalPen;
        private readonly Pen _snowStarPen;
        private readonly RadialGradientBrush _snowCrystalFillBrush;
        private readonly RadialGradientBrush _snowAuraBrush;
        private readonly RadialGradientBrush[] _snowDropBrushes;
        private readonly SolidColorBrush _snowDustBrush;
        private readonly LinearGradientBrush _frostBandBrush;

        // Spring Sakura resources (2 petals + pollen motes)
        private readonly StreamGeometry _sakuraGeoA;
        private readonly StreamGeometry _sakuraGeoB;
        private readonly LinearGradientBrush[] _sakuraBrushes;
        private readonly Pen _sakuraEdgePen;
        private readonly RadialGradientBrush _sakuraMoteBrush;

        // Summer Firefly resources (outer halo + core + trail)
        private readonly RadialGradientBrush[] _fireflyHaloBrushes;
        private readonly RadialGradientBrush _fireflyCoreBrush;

        // Autumn Leaf resources (5-lobe maple + ginkgo fan)
        private readonly StreamGeometry _mapleLeafGeo;
        private readonly StreamGeometry _ginkgoLeafGeo;
        private readonly LinearGradientBrush[] _leafBrushes;
        private readonly Pen _leafEdgePen;

        public SeasonCanvas()
        {
            IsHitTestVisible = false;

            // --- Winter Snow ---
            _snowCrystalGeo = BuildDendriticSnowflakeGeometry(8.5);
            _snowCrystalGeo.Freeze();

            _snowStarGeo = BuildStarburstSnowflakeGeometry(7.2);
            _snowStarGeo.Freeze();

            _snowCrystalPen = new Pen(new SolidColorBrush(Color.FromArgb(228, 245, 252, 255)), 0.95);
            _snowCrystalPen.StartLineCap = PenLineCap.Round;
            _snowCrystalPen.EndLineCap = PenLineCap.Round;
            _snowCrystalPen.LineJoin = PenLineJoin.Round;
            _snowCrystalPen.Freeze();

            _snowStarPen = new Pen(new SolidColorBrush(Color.FromArgb(120, 255, 255, 255)), 0.45);
            _snowStarPen.LineJoin = PenLineJoin.Round;
            _snowStarPen.Freeze();

            _snowCrystalFillBrush = CreateRadialBrush(
                Color.FromArgb(245, 255, 255, 255),
                Color.FromArgb(200, 220, 242, 255),
                Color.FromArgb(120, 184, 224, 255));

            _snowAuraBrush = CreateRadialBrush(
                Color.FromArgb(110, 232, 246, 255),
                Color.FromArgb(45, 200, 232, 255),
                Color.FromArgb(0, 200, 232, 255));

            _snowDropBrushes = new RadialGradientBrush[2];
            _snowDropBrushes[0] = CreateTightSnowdropBrush(
                Color.FromArgb(245, 255, 255, 255),
                Color.FromArgb(215, 234, 248, 255),
                Color.FromArgb(64, 196, 228, 255));
            _snowDropBrushes[1] = CreateTightSnowdropBrush(
                Color.FromArgb(225, 245, 250, 255),
                Color.FromArgb(180, 214, 238, 255),
                Color.FromArgb(45, 184, 222, 252));

            _snowDustBrush = new SolidColorBrush(Color.FromArgb(220, 242, 250, 255));
            _snowDustBrush.Freeze();

            _frostBandBrush = new LinearGradientBrush(
                Color.FromArgb(0, 228, 244, 255),
                Color.FromArgb(22, 228, 244, 255),
                new Point(0, 0),
                new Point(0, 1));
            _frostBandBrush.Freeze();

            // --- Spring Sakura ---
            _sakuraGeoA = new StreamGeometry();
            using (StreamGeometryContext ctx = _sakuraGeoA.Open())
            {
                ctx.BeginFigure(new Point(-5.8, 0.2), true, true);
                ctx.BezierTo(new Point(-3.6, -4.6), new Point(2.2, -4.8), new Point(6.0, -1.6), true, true);
                ctx.LineTo(new Point(3.8, 0.0), true, true);
                ctx.LineTo(new Point(6.0, 1.6), true, true);
                ctx.BezierTo(new Point(2.2, 4.8), new Point(-3.6, 4.6), new Point(-5.8, 0.2), true, true);
            }
            _sakuraGeoA.Freeze();

            _sakuraGeoB = new StreamGeometry();
            using (StreamGeometryContext ctx = _sakuraGeoB.Open())
            {
                ctx.BeginFigure(new Point(-5.5, 0.4), true, true);
                ctx.BezierTo(new Point(-2.2, -3.2), new Point(3.0, -3.0), new Point(5.6, -0.6), true, true);
                ctx.LineTo(new Point(4.0, 0.3), true, true);
                ctx.BezierTo(new Point(2.0, 2.4), new Point(-2.6, 2.5), new Point(-5.5, 0.4), true, true);
            }
            _sakuraGeoB.Freeze();

            _sakuraBrushes = new LinearGradientBrush[3];
            _sakuraBrushes[0] = CreateLinearBrush(Color.FromArgb(238, 255, 236, 244), Color.FromArgb(210, 255, 178, 208));
            _sakuraBrushes[1] = CreateLinearBrush(Color.FromArgb(235, 255, 246, 250), Color.FromArgb(204, 255, 198, 222));
            _sakuraBrushes[2] = CreateLinearBrush(Color.FromArgb(228, 255, 214, 230), Color.FromArgb(196, 238, 146, 182));

            _sakuraEdgePen = new Pen(new SolidColorBrush(Color.FromArgb(80, 255, 247, 250)), 0.55);
            _sakuraEdgePen.Freeze();

            _sakuraMoteBrush = CreateRadialBrush(
                Color.FromArgb(235, 255, 240, 248),
                Color.FromArgb(140, 255, 192, 218),
                Color.FromArgb(0, 255, 192, 218));

            // --- Summer Fireflies ---
            _fireflyHaloBrushes = new RadialGradientBrush[2];
            _fireflyHaloBrushes[0] = CreateRadialBrush(
                Color.FromArgb(170, 224, 255, 145),
                Color.FromArgb(80, 186, 255, 108),
                Color.FromArgb(0, 160, 255, 85));
            _fireflyHaloBrushes[1] = CreateRadialBrush(
                Color.FromArgb(170, 255, 230, 130),
                Color.FromArgb(80, 255, 204, 90),
                Color.FromArgb(0, 255, 184, 58));

            _fireflyCoreBrush = CreateRadialBrush(
                Color.FromArgb(255, 255, 255, 244),
                Color.FromArgb(224, 255, 248, 200),
                Color.FromArgb(0, 255, 232, 144));

            // --- Autumn Leaves ---
            _mapleLeafGeo = BuildMapleLeafGeometry();
            _mapleLeafGeo.Freeze();

            _ginkgoLeafGeo = BuildGinkgoLeafGeometry();
            _ginkgoLeafGeo.Freeze();

            _leafBrushes = new LinearGradientBrush[4];
            _leafBrushes[0] = CreateLinearBrush(Color.FromArgb(232, 238, 92, 62), Color.FromArgb(204, 178, 44, 36));
            _leafBrushes[1] = CreateLinearBrush(Color.FromArgb(232, 248, 152, 68), Color.FromArgb(204, 208, 96, 32));
            _leafBrushes[2] = CreateLinearBrush(Color.FromArgb(232, 248, 204, 74), Color.FromArgb(204, 216, 152, 30));
            _leafBrushes[3] = CreateLinearBrush(Color.FromArgb(224, 212, 104, 58), Color.FromArgb(196, 144, 56, 32));

            _leafEdgePen = new Pen(new SolidColorBrush(Color.FromArgb(64, 255, 232, 196)), 0.5);
            _leafEdgePen.Freeze();
        }

        private static StreamGeometry BuildDendriticSnowflakeGeometry(double radius)
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                for (int k = 0; k < 6; k++)
                {
                    double a = k * Math.PI / 3.0;
                    double cos = Math.Cos(a);
                    double sin = Math.Sin(a);

                    // Main arm
                    ctx.BeginFigure(new Point(0, 0), false, false);
                    ctx.LineTo(new Point(cos * radius, sin * radius), true, false);

                    // Two pairs of symmetric 45-degree side twigs
                    double[] stations = new double[] { 0.46, 0.74 };
                    double[] twigLens = new double[] { radius * 0.34, radius * 0.24 };
                    for (int s = 0; s < stations.Length; s++)
                    {
                        double bx = cos * (radius * stations[s]);
                        double by = sin * (radius * stations[s]);
                        double a1 = a + Math.PI * 0.28;
                        double a2 = a - Math.PI * 0.28;

                        ctx.BeginFigure(new Point(bx, by), false, false);
                        ctx.LineTo(new Point(bx + Math.Cos(a1) * twigLens[s], by + Math.Sin(a1) * twigLens[s]), true, false);

                        ctx.BeginFigure(new Point(bx, by), false, false);
                        ctx.LineTo(new Point(bx + Math.Cos(a2) * twigLens[s], by + Math.Sin(a2) * twigLens[s]), true, false);
                    }
                }

                // Tiny inner hexagon ring
                double hexR = radius * 0.24;
                ctx.BeginFigure(new Point(hexR, 0), false, true);
                for (int k = 1; k < 6; k++)
                {
                    double a = k * Math.PI / 3.0;
                    ctx.LineTo(new Point(Math.Cos(a) * hexR, Math.Sin(a) * hexR), true, false);
                }
            }
            return geo;
        }

        private static StreamGeometry BuildStarburstSnowflakeGeometry(double radius)
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                double innerR = radius * 0.22;
                ctx.BeginFigure(new Point(radius, 0), true, true);
                for (int i = 1; i < 12; i++)
                {
                    double a = i * Math.PI / 6.0;
                    double r = (i % 2 == 0) ? radius : innerR;
                    ctx.LineTo(new Point(Math.Cos(a) * r, Math.Sin(a) * r), true, true);
                }
            }
            return geo;
        }

        private static StreamGeometry BuildMapleLeafGeometry()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                // Authentic 5-lobe maple silhouette with delicate stem
                ctx.BeginFigure(new Point(0.0, 7.6), true, true);
                ctx.LineTo(new Point(0.6, 4.4), true, true);
                ctx.LineTo(new Point(4.6, 5.0), true, true);
                ctx.LineTo(new Point(3.8, 2.2), true, true);
                ctx.LineTo(new Point(7.4, 0.2), true, true);
                ctx.LineTo(new Point(4.4, -1.2), true, true);
                ctx.LineTo(new Point(5.6, -4.4), true, true);
                ctx.LineTo(new Point(2.2, -3.4), true, true);
                ctx.LineTo(new Point(0.0, -7.8), true, true);
                ctx.LineTo(new Point(-2.2, -3.4), true, true);
                ctx.LineTo(new Point(-5.6, -4.4), true, true);
                ctx.LineTo(new Point(-4.4, -1.2), true, true);
                ctx.LineTo(new Point(-7.4, 0.2), true, true);
                ctx.LineTo(new Point(-3.8, 2.2), true, true);
                ctx.LineTo(new Point(-4.6, 5.0), true, true);
                ctx.LineTo(new Point(-0.6, 4.4), true, true);
            }
            return geo;
        }

        private static StreamGeometry BuildGinkgoLeafGeometry()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                ctx.BeginFigure(new Point(0.0, 6.2), true, true);
                ctx.LineTo(new Point(0.5, 2.8), true, true);
                ctx.BezierTo(new Point(3.8, 1.4), new Point(6.6, -1.8), new Point(5.8, -4.6), true, true);
                ctx.BezierTo(new Point(3.6, -6.2), new Point(1.2, -5.6), new Point(0.3, -3.2), true, true);
                ctx.LineTo(new Point(0.0, -4.4), true, true);
                ctx.LineTo(new Point(-0.3, -3.2), true, true);
                ctx.BezierTo(new Point(-1.2, -5.6), new Point(-3.6, -6.2), new Point(-5.8, -4.6), true, true);
                ctx.BezierTo(new Point(-6.6, -1.8), new Point(-3.8, 1.4), new Point(-0.5, 2.8), true, true);
            }
            return geo;
        }

        private static RadialGradientBrush CreateRadialBrush(Color center, Color mid, Color edge)
        {
            RadialGradientBrush b = new RadialGradientBrush();
            b.GradientStops.Add(new GradientStop(center, 0.0));
            b.GradientStops.Add(new GradientStop(mid, 0.48));
            b.GradientStops.Add(new GradientStop(edge, 1.0));
            b.Freeze();
            return b;
        }

        private static RadialGradientBrush CreateTightSnowdropBrush(Color core, Color mid, Color edge)
        {
            RadialGradientBrush b = new RadialGradientBrush();
            b.GradientStops.Add(new GradientStop(core, 0.0));
            b.GradientStops.Add(new GradientStop(mid, 0.50));
            b.GradientStops.Add(new GradientStop(edge, 0.78));
            b.GradientStops.Add(new GradientStop(Color.FromArgb(0, edge.R, edge.G, edge.B), 1.0));
            b.Freeze();
            return b;
        }

        private static LinearGradientBrush CreateLinearBrush(Color c1, Color c2)
        {
            LinearGradientBrush b = new LinearGradientBrush(c1, c2, new Point(0, 0), new Point(1, 1));
            b.Freeze();
            return b;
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
                    // Hero dendritic 6-branch crystal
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
                    // Starburst 6-petal ice crystal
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
                    // Crisp soft snowdrop
                    p.ShapeKind = 2;
                    p.Size = 1.7 + _rng.NextDouble() * 1.4;
                    p.Vx = (_rng.NextDouble() - 0.35) * 14.0;
                    p.Vy = (18.0 + _rng.NextDouble() * 20.0) * depth;
                    p.AngularVel = 0.0;
                    p.FlutterSpeed = 0.9 + _rng.NextDouble() * 1.1;
                    p.ColorIdx = _rng.Next(0, _snowDropBrushes.Length);
                    p.BaseAlpha = 0.55 + depth * 0.32;
                }
                else
                {
                    // Fine twinkling snow dust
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
                    p.ColorIdx = _rng.Next(0, _sakuraBrushes.Length);
                    p.BaseAlpha = 0.58 + depth * 0.30;
                }
                else
                {
                    // Delicate blush pollen mote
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
                p.ColorIdx = _rng.Next(0, _fireflyHaloBrushes.Length);
                p.BaseAlpha = 0.72 + _rng.NextDouble() * 0.24;
            }
            else // autumn
            {
                p.ShapeKind = (_rng.NextDouble() < 0.62) ? 0 : 1; // 0=Maple, 1=Ginkgo
                p.Size = (0.78 + _rng.NextDouble() * 0.52) * depth;
                p.Vx = (_rng.NextDouble() - 0.35) * 16.0;
                p.Vy = (22.0 + _rng.NextDouble() * 22.0) * depth;
                p.AngularVel = (_rng.NextDouble() - 0.5) * 55.0;
                p.FlutterSpeed = 1.35 + _rng.NextDouble() * 1.2;
                p.ColorIdx = (p.ShapeKind == 1) ? 2 : _rng.Next(0, _leafBrushes.Length);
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
                else // autumn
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
                dc.DrawRectangle(_frostBandBrush, null, new Rect(0, h - bandH, w, bandH));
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
                        double alpha = p.BaseAlpha * shimmer * _masterOpacity;
                        Matrix mat = Matrix.Identity;
                        mat.Scale(p.Size, p.Size);
                        mat.Rotate(p.Angle);
                        mat.Translate(p.X, p.Y);
                        p.Transform.Matrix = mat;

                        dc.PushOpacity(alpha);
                        dc.PushTransform(p.Transform);
                        dc.DrawEllipse(_snowAuraBrush, null, new Point(0, 0), 9.5, 9.5);
                        dc.DrawGeometry(null, _snowCrystalPen, _snowCrystalGeo);
                        dc.Pop();
                        dc.Pop();
                    }
                    else if (p.ShapeKind == 1)
                    {
                        double shimmer = 0.78 + 0.22 * Math.Cos(p.Phase * 1.5);
                        double alpha = p.BaseAlpha * shimmer * _masterOpacity;
                        Matrix mat = Matrix.Identity;
                        mat.Scale(p.Size, p.Size);
                        mat.Rotate(p.Angle);
                        mat.Translate(p.X, p.Y);
                        p.Transform.Matrix = mat;

                        dc.PushOpacity(alpha);
                        dc.PushTransform(p.Transform);
                        dc.DrawEllipse(_snowAuraBrush, null, new Point(0, 0), 8.2, 8.2);
                        dc.DrawGeometry(_snowCrystalFillBrush, _snowStarPen, _snowStarGeo);
                        dc.Pop();
                        dc.Pop();
                    }
                    else if (p.ShapeKind == 2)
                    {
                        double alpha = p.BaseAlpha * _masterOpacity;
                        dc.PushOpacity(alpha);
                        dc.DrawEllipse(_snowDropBrushes[p.ColorIdx], null, new Point(p.X, p.Y), p.Size, p.Size);
                        dc.Pop();
                    }
                    else
                    {
                        double twinkle = 0.55 + 0.45 * Math.Sin(p.Phase * 2.1);
                        double alpha = p.BaseAlpha * twinkle * _masterOpacity;
                        dc.PushOpacity(alpha);
                        dc.DrawEllipse(_snowDustBrush, null, new Point(p.X, p.Y), p.Size, p.Size);
                        dc.Pop();
                    }
                }
                else if (_season == "summer")
                {
                    double pulse = 0.16 + 0.84 * Math.Pow(Math.Sin(p.Phase), 2.0);
                    double alpha = p.BaseAlpha * pulse * _masterOpacity;
                    double haloR = p.Size * 2.1;
                    double coreR = p.Size * 0.42;

                    // Faint glowing trail dots behind velocity
                    dc.PushOpacity(alpha * 0.28);
                    dc.DrawEllipse(_fireflyCoreBrush, null, new Point(p.X - p.Vx * 0.14, p.Y - p.Vy * 0.14), coreR * 0.85, coreR * 0.85);
                    dc.Pop();

                    dc.PushOpacity(alpha * 0.14);
                    dc.DrawEllipse(_fireflyCoreBrush, null, new Point(p.X - p.Vx * 0.28, p.Y - p.Vy * 0.28), coreR * 0.65, coreR * 0.65);
                    dc.Pop();

                    // Outer halo + bright core
                    dc.PushOpacity(alpha);
                    dc.DrawEllipse(_fireflyHaloBrushes[p.ColorIdx], null, new Point(p.X, p.Y), haloR, haloR);
                    dc.DrawEllipse(_fireflyCoreBrush, null, new Point(p.X, p.Y), coreR, coreR);
                    dc.Pop();
                }
                else if (_season == "spring")
                {
                    if (p.ShapeKind == 2)
                    {
                        double twinkle = 0.55 + 0.45 * Math.Sin(p.Phase * 1.8);
                        dc.PushOpacity(p.BaseAlpha * twinkle * _masterOpacity);
                        dc.DrawEllipse(_sakuraMoteBrush, null, new Point(p.X, p.Y), p.Size * 1.5, p.Size * 1.5);
                        dc.Pop();
                    }
                    else
                    {
                        double flutterScaleY = 0.40 + 0.60 * Math.Abs(Math.Cos(p.Phase * 1.15));
                        double alpha = p.BaseAlpha * _masterOpacity;
                        StreamGeometry geo = (p.ShapeKind == 1) ? _sakuraGeoB : _sakuraGeoA;
                        Matrix mat = Matrix.Identity;
                        mat.Scale(p.Size, p.Size * flutterScaleY);
                        mat.Rotate(p.Angle);
                        mat.Translate(p.X, p.Y);
                        p.Transform.Matrix = mat;

                        dc.PushOpacity(alpha);
                        dc.PushTransform(p.Transform);
                        dc.DrawGeometry(_sakuraBrushes[p.ColorIdx], _sakuraEdgePen, geo);
                        dc.Pop();
                        dc.Pop();
                    }
                }
                else // autumn
                {
                    double flutterScaleY = 0.52 + 0.48 * Math.Abs(Math.Cos(p.Phase));
                    double alpha = p.BaseAlpha * _masterOpacity;
                    StreamGeometry geo = (p.ShapeKind == 1) ? _ginkgoLeafGeo : _mapleLeafGeo;
                    Matrix mat = Matrix.Identity;
                    mat.Scale(p.Size, p.Size * flutterScaleY);
                    mat.Rotate(p.Angle);
                    mat.Translate(p.X, p.Y);
                    p.Transform.Matrix = mat;

                    dc.PushOpacity(alpha);
                    dc.PushTransform(p.Transform);
                    dc.DrawGeometry(_leafBrushes[p.ColorIdx], _leafEdgePen, geo);
                    dc.Pop();
                    dc.Pop();
                }
            }
        }

        public static void RenderPreviewPng(string season, string outPngPath, int width, int height)
        {
            SeasonCanvas canvas = new SeasonCanvas();
            canvas.Configure(season, 64, 0.85, true);
            canvas.Measure(new Size(width, height));
            canvas.Arrange(new Rect(0, 0, width, height));
            for (int f = 0; f < 45; f++)
            {
                canvas.Step(0.033, width, height);
            }

            DrawingVisual dv = new DrawingVisual();
            using (DrawingContext dc = dv.RenderOpen())
            {
                LinearGradientBrush bg = new LinearGradientBrush(
                    Color.FromRgb(18, 21, 31),
                    Color.FromRgb(12, 14, 22),
                    new Point(0, 0),
                    new Point(0, 1));
                dc.DrawRectangle(bg, null, new Rect(0, 0, width, height));

                SolidColorBrush bubble = new SolidColorBrush(Color.FromArgb(38, 255, 255, 255));
                dc.DrawRoundedRectangle(bubble, null, new Rect(36, 44, width * 0.52, 52), 12, 12);
                dc.DrawRoundedRectangle(bubble, null, new Rect(36, 114, width * 0.70, 82), 12, 12);
            }

            RenderTargetBitmap rtb = new RenderTargetBitmap(width, height, 96, 96, PixelFormats.Pbgra32);
            rtb.Render(dv);
            rtb.Render(canvas);

            string dir = Path.GetDirectoryName(outPngPath);
            if (!string.IsNullOrEmpty(dir) && !Directory.Exists(dir))
            {
                Directory.CreateDirectory(dir);
            }

            PngBitmapEncoder encoder = new PngBitmapEncoder();
            encoder.Frames.Add(BitmapFrame.Create(rtb));
            using (FileStream fs = File.Create(outPngPath))
            {
                encoder.Save(fs);
            }
        }
    }
}

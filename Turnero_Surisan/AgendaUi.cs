namespace TurneroSurisan {
using System;using System.Collections.Generic;using System.Drawing;using System.Windows.Forms;
class WheelGrid:DataGridView,IMessageFilter {
 bool registered;int verticalPending,horizontalPending;
 [System.Runtime.InteropServices.DllImport("user32.dll")]static extern IntPtr WindowFromPoint(Point point);
 protected override void OnHandleCreated(EventArgs e){base.OnHandleCreated(e);if(!registered){Application.AddMessageFilter(this);registered=true;}}
 protected override void OnHandleDestroyed(EventArgs e){if(registered){Application.RemoveMessageFilter(this);registered=false;}base.OnHandleDestroyed(e);}
 public static Point WheelPoint(IntPtr value){long v=value.ToInt64();return new Point(unchecked((short)(v&65535)),unchecked((short)((v>>16)&65535)));}
 bool Owns(Control target){var host=Parent as GridHost;for(Control c=target;c!=null;c=c.Parent)if(c==this||host!=null&&c==host)return true;return false;}
 bool OverHorizontal(Point point){var host=Parent as GridHost;if(host!=null)return host.H.Visible&&host.H.RectangleToScreen(host.H.ClientRectangle).Contains(point);foreach(Control c in Controls)if(c is HScrollBar&&c.Visible&&c.RectangleToScreen(c.ClientRectangle).Contains(point))return true;return false;}
 public bool PreFilterMessage(ref Message message){return RouteWheel(ref message);}
 internal bool RouteWheel(ref Message message){if(message.Msg!=0x20A&&message.Msg!=0x20E||IsDisposed||!IsHandleCreated||!Visible||!Enabled)return false;var form=FindForm();if(form==null||!form.Enabled)return false;int keys=(int)(message.WParam.ToInt64()&65535);if((keys&8)!=0)return false;Point point=WheelPoint(message.LParam);IntPtr hit=WindowFromPoint(point);if(hit==IntPtr.Zero||!Owns(Control.FromChildHandle(hit)))return false;int delta=unchecked((short)((message.WParam.ToInt64()>>16)&65535));bool nativeHorizontal=message.Msg==0x20E;bool horizontal=nativeHorizontal||(keys&4)!=0||OverHorizontal(point);MoveWheel(delta,horizontal,nativeHorizontal,SystemInformation.MouseWheelScrollLines);message.Result=IntPtr.Zero;return true;}
 protected override void WndProc(ref Message m){if(RouteWheel(ref m))return;base.WndProc(ref m);}
 internal void MoveWheel(int delta,bool horizontal,bool nativeHorizontal,int lines){if(lines==0){verticalPending=horizontalPending=0;return;}int direction=horizontal&&nativeHorizontal?delta:-delta;int amount=(horizontal?horizontalPending:verticalPending)+direction;int notches=amount/120;if(horizontal)horizontalPending=amount%120;else verticalPending=amount%120;if(notches==0)return;var host=Parent as GridHost;
  if(horizontal){if(host!=null)host.UpdateBars();int max=0;if(host!=null)max=Math.Max(0,host.H.Maximum-host.H.LargeChange+1);else{HScrollBar bar=null;foreach(Control c in Controls)if(c is HScrollBar){bar=(HScrollBar)c;break;}if(bar!=null&&bar.Visible)max=Math.Max(0,bar.Maximum-bar.LargeChange+1);}int step=lines<0?Math.Max(40,ClientSize.Width-40):Math.Max(1,lines)*40;long target=(long)HorizontalScrollingOffset+(long)notches*step;HorizontalScrollingOffset=(int)Math.Max(0,Math.Min((long)max,target));}
  else{var rows=new List<int>();foreach(DataGridViewRow row in Rows)if(row.Visible&&!row.Frozen&&!row.IsNewRow)rows.Add(row.Index);if(rows.Count==0)return;int shown=Math.Max(1,DisplayedRowCount(false));int index=rows.IndexOf(FirstDisplayedScrollingRowIndex);if(index<0)index=0;int step=lines<0?Math.Max(1,shown-1):Math.Max(1,lines);long target=(long)index+(long)notches*step;int limit=Math.Max(0,rows.Count-shown);FirstDisplayedScrollingRowIndex=rows[(int)Math.Max(0,Math.Min((long)limit,target))];}
  if(host!=null)host.UpdateBars();
 }
}
class WheelHScrollBar:HScrollBar {
 protected override void WndProc(ref Message m){var host=Parent as GridHost;var grid=host==null?null:host.Grid as WheelGrid;if(grid!=null&&grid.RouteWheel(ref m))return;base.WndProc(ref m);}
}
class WheelVScrollBar:VScrollBar {
 protected override void WndProc(ref Message m){var host=Parent as GridHost;var grid=host==null?null:host.Grid as WheelGrid;if(grid!=null&&grid.RouteWheel(ref m))return;base.WndProc(ref m);}
}
class GridHost:Panel {
 public DataGridView Grid;public HScrollBar H=new WheelHScrollBar();public VScrollBar V=new WheelVScrollBar();
 public GridHost(DataGridView g){Grid=g;Dock=DockStyle.Fill;Padding=new Padding(0);g.ScrollBars=ScrollBars.None;g.Dock=DockStyle.Fill;H.Dock=DockStyle.Bottom;H.Height=19;V.Dock=DockStyle.Right;V.Width=19;Controls.Add(g);Controls.Add(V);Controls.Add(H);H.Scroll+=delegate(object o,ScrollEventArgs e){try{g.HorizontalScrollingOffset=e.NewValue;}catch{}};V.Scroll+=delegate(object o,ScrollEventArgs e){if(g.Rows.Count>0){int n=Math.Min(e.NewValue,g.Rows.Count-1);try{g.FirstDisplayedScrollingRowIndex=n;}catch{}}};g.Scroll+=delegate{SyncFromGrid();};Resize+=delegate{UpdateBars();};}
 public void UpdateBars(){if(Grid.IsDisposed)return;int total=Grid.RowHeadersVisible?Grid.RowHeadersWidth:0;foreach(DataGridViewColumn c in Grid.Columns)if(c.Visible)total+=c.Width;int view=Math.Max(1,Grid.ClientSize.Width);H.Minimum=0;H.LargeChange=view;H.SmallChange=40;H.Maximum=Math.Max(0,total-1);H.Enabled=total>view;int maxH=Math.Max(0,H.Maximum-H.LargeChange+1);if(H.Value>maxH)H.Value=maxH;int rows=Grid.Rows.Count;int shown=Math.Max(1,(Grid.ClientSize.Height-Grid.ColumnHeadersHeight)/Math.Max(1,Grid.RowTemplate.Height));V.Minimum=0;V.LargeChange=shown;V.SmallChange=1;V.Maximum=Math.Max(0,rows-1);V.Enabled=rows>shown;int maxV=Math.Max(0,V.Maximum-V.LargeChange+1);if(V.Value>maxV)V.Value=maxV;}
 void SyncFromGrid(){if(Grid.HorizontalScrollingOffset>=H.Minimum&&Grid.HorizontalScrollingOffset<=Math.Max(H.Minimum,H.Maximum-H.LargeChange+1))H.Value=Grid.HorizontalScrollingOffset;if(Grid.Rows.Count>0){int r=Grid.FirstDisplayedScrollingRowIndex;int max=Math.Max(V.Minimum,V.Maximum-V.LargeChange+1);if(r>=V.Minimum&&r<=max)V.Value=r;}}
}

static class TurneroTheme {
 public static readonly Color Ink=Color.FromArgb(24,36,53),Muted=Color.FromArgb(107,122,143),Bg=Color.FromArgb(243,246,250),Line=Color.FromArgb(228,234,241),Yellow=Color.FromArgb(255,207,25);
 public static void Button(Button b,bool primary){b.FlatStyle=FlatStyle.Flat;b.FlatAppearance.BorderColor=primary?Yellow:Line;b.FlatAppearance.BorderSize=1;b.BackColor=primary?Yellow:Color.White;b.ForeColor=Ink;b.Font=new Font("Segoe UI",9.5f,FontStyle.Bold);b.Cursor=Cursors.Hand;b.Height=34;b.MinimumSize=new Size(0,34);b.TextAlign=ContentAlignment.MiddleCenter;b.ImageAlign=ContentAlignment.MiddleCenter;b.Padding=new Padding(8,0,8,0);b.UseVisualStyleBackColor=false;}
 public static void Grid(DataGridView g){g.BackgroundColor=Color.White;g.BorderStyle=BorderStyle.None;g.CellBorderStyle=DataGridViewCellBorderStyle.SingleHorizontal;g.GridColor=Line;g.EnableHeadersVisualStyles=false;g.RowHeadersVisible=false;g.ColumnHeadersBorderStyle=DataGridViewHeaderBorderStyle.None;g.ColumnHeadersHeightSizeMode=DataGridViewColumnHeadersHeightSizeMode.DisableResizing;g.ColumnHeadersHeight=30;g.ColumnHeadersDefaultCellStyle=new DataGridViewCellStyle{BackColor=Color.FromArgb(246,248,251),ForeColor=Muted,Font=new Font("Segoe UI",8.5f),Padding=new Padding(4,0,0,0)};g.DefaultCellStyle=new DataGridViewCellStyle{BackColor=Color.White,ForeColor=Ink,SelectionBackColor=Color.FromArgb(233,243,255),SelectionForeColor=Ink,Font=new Font("Segoe UI",9),Padding=new Padding(4,0,0,0)};g.RowTemplate.Height=32;g.AllowUserToResizeRows=false;g.ClearSelection();}
}


class Appointment { public string Fecha="",Hora="",Cliente="",Telefono="",Modelo="",Patente="",Chasis="",Motor="",Servicio=""; }

public class TurneroPreviewWindow:Form {
 readonly List<Bitmap> pages;readonly Panel viewport=new Panel();readonly PictureBox picture=new PictureBox();readonly Label pageLabel=new Label();readonly ComboBox zoom=new ComboBox();readonly Button previous=new Button(),next=new Button();int index;
 public TurneroPreviewWindow(List<Bitmap> images,Action print){
 pages=images;Text="Vista previa del turnero";StartPosition=FormStartPosition.CenterParent;Size=new Size(1120,850);MinimumSize=new Size(900,500);BackColor=TurneroTheme.Bg;Font=new Font("Segoe UI",10);KeyPreview=true;
 var layout=new TableLayoutPanel{Dock=DockStyle.Fill,ColumnCount=1,RowCount=2,Margin=new Padding(0)};layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent,100));layout.RowStyles.Add(new RowStyle(SizeType.Absolute,56));layout.RowStyles.Add(new RowStyle(SizeType.Percent,100));Controls.Add(layout);
 var toolbar=new FlowLayoutPanel{Dock=DockStyle.Fill,WrapContents=false,Padding=new Padding(12,10,12,8),Margin=new Padding(0),BackColor=Color.White};layout.Controls.Add(toolbar,0,0);
 var close=new Button{Text="Cerrar vista previa",Width=162};previous.Text="Anterior";previous.Width=96;next.Text="Siguiente";next.Width=96;var printButton=new Button{Text="Imprimir",Width=96};
 foreach(var button in new[]{close,previous,next,printButton}){TurneroTheme.Button(button,button==close);button.Margin=new Padding(0,0,8,0);toolbar.Controls.Add(button);}
 pageLabel.AutoSize=false;pageLabel.Size=new Size(112,34);pageLabel.TextAlign=ContentAlignment.MiddleCenter;pageLabel.ForeColor=TurneroTheme.Muted;pageLabel.Margin=new Padding(0,0,8,0);toolbar.Controls.Add(pageLabel);
 zoom.DropDownStyle=ComboBoxStyle.DropDownList;zoom.Width=154;zoom.Items.AddRange(new object[]{"Ajustar al ancho","50 %","75 %","100 %","125 %"});zoom.Margin=new Padding(0,4,0,0);toolbar.Controls.Add(zoom);
 viewport.Dock=DockStyle.Fill;viewport.AutoScroll=true;viewport.BackColor=Color.FromArgb(216,223,232);viewport.Margin=new Padding(0);viewport.Controls.Add(picture);picture.Location=new Point(16,16);picture.SizeMode=PictureBoxSizeMode.StretchImage;picture.BackColor=Color.White;layout.Controls.Add(viewport,0,1);
 close.Click+=delegate{Close();};previous.Click+=delegate{if(index>0){index--;RenderPage();}};next.Click+=delegate{if(index+1<pages.Count){index++;RenderPage();}};printButton.Click+=delegate{if(print!=null)print();};zoom.SelectedIndexChanged+=delegate{RenderPage();};viewport.Resize+=delegate{if(zoom.SelectedIndex==0)RenderPage();};zoom.SelectedIndex=0;RenderPage();
 }
 void RenderPage(){if(pages.Count==0)return;picture.Image=pages[index];float factor=zoom.SelectedIndex==0?Math.Max(.2f,Math.Min(1.5f,(viewport.ClientSize.Width-52f)/pages[index].Width)):zoom.SelectedIndex==1?.5f:zoom.SelectedIndex==2?.75f:zoom.SelectedIndex==3?1f:1.25f;picture.Size=new Size((int)(pages[index].Width*factor),(int)(pages[index].Height*factor));viewport.AutoScrollPosition=Point.Empty;viewport.AutoScrollMinSize=new Size(picture.Width+32,picture.Height+32);pageLabel.Text="Página "+(index+1)+" / "+pages.Count;previous.Enabled=index>0;next.Enabled=index+1<pages.Count;}
 protected override bool ProcessCmdKey(ref Message msg,Keys keyData){if(keyData==Keys.Escape){Close();return true;}return base.ProcessCmdKey(ref msg,keyData);}
 protected override void Dispose(bool disposing){if(disposing){picture.Image=null;foreach(var page in pages)page.Dispose();pages.Clear();}base.Dispose(disposing);}
}


}

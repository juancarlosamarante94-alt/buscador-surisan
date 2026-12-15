namespace TurneroSurisan {
using System;using System.Text;using System.Drawing;using System.Windows.Forms;
static class Tools {
 public static string N(string value){if(String.IsNullOrWhiteSpace(value))return "";var text=new StringBuilder();foreach(char c in value.ToUpperInvariant())if(Char.IsLetterOrDigit(c))text.Append(c);return text.ToString();}
 public static DataGridView Grid(string[] names,int[] widths){var g=new WheelGrid{Dock=DockStyle.Fill,ReadOnly=true,AllowUserToAddRows=false,AllowUserToDeleteRows=false,AllowUserToOrderColumns=true,MultiSelect=false,SelectionMode=DataGridViewSelectionMode.CellSelect,BackgroundColor=Color.White,AutoGenerateColumns=false,AutoSizeColumnsMode=DataGridViewAutoSizeColumnsMode.None,ScrollBars=ScrollBars.Both,ColumnHeadersHeight=36,ColumnHeadersHeightSizeMode=DataGridViewColumnHeadersHeightSizeMode.DisableResizing};g.RowTemplate.Height=31;g.ColumnHeadersDefaultCellStyle.Font=new Font("Segoe UI",9.5f,FontStyle.Bold);for(int i=0;i<names.Length;i++)g.Columns.Add(new DataGridViewTextBoxColumn{Name=names[i],HeaderText=names[i],Width=widths[i],MinimumWidth=70,AutoSizeMode=DataGridViewAutoSizeColumnMode.None,SortMode=DataGridViewColumnSortMode.NotSortable});return g;}
}
}


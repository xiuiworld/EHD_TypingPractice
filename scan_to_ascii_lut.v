`timescale 1ns/1ps
module scan_to_ascii_lut(
    input  wire [7:0] scan,
    input  wire       shift,
    output reg  [7:0] ascii
);
    always @(*) begin
        case ({shift, scan})
            9'h016: ascii <= "1";  9'h116: ascii <= "!";
            9'h01e: ascii <= "2";  9'h11e: ascii <= "@";
            9'h026: ascii <= "3";  9'h126: ascii <= "#";
            9'h025: ascii <= "4";  9'h125: ascii <= "$";
            9'h02e: ascii <= "5";  9'h12e: ascii <= "%";
            9'h036: ascii <= "6";  9'h136: ascii <= "^";
            9'h03d: ascii <= "7";  9'h13d: ascii <= "&";
            9'h03e: ascii <= "8";  9'h13e: ascii <= "*";
            9'h046: ascii <= "9";  9'h146: ascii <= "(";
            9'h045: ascii <= "0";  9'h145: ascii <= ")";
            9'h01c: ascii <= "a";  9'h11c: ascii <= "A";
            9'h032: ascii <= "b";  9'h132: ascii <= "B";
            9'h021: ascii <= "c";  9'h121: ascii <= "C";
            9'h023: ascii <= "d";  9'h123: ascii <= "D";
            9'h024: ascii <= "e";  9'h124: ascii <= "E";
            9'h02b: ascii <= "f";  9'h12b: ascii <= "F";
            9'h034: ascii <= "g";  9'h134: ascii <= "G";
            9'h033: ascii <= "h";  9'h133: ascii <= "H";
            9'h043: ascii <= "i";  9'h143: ascii <= "I";
            9'h03b: ascii <= "j";  9'h13b: ascii <= "J";
            9'h042: ascii <= "k";  9'h142: ascii <= "K";
            9'h04b: ascii <= "l";  9'h14b: ascii <= "L";
            9'h03a: ascii <= "m";  9'h13a: ascii <= "M";
            9'h031: ascii <= "n";  9'h131: ascii <= "N";
            9'h044: ascii <= "o";  9'h144: ascii <= "O";
            9'h04d: ascii <= "p";  9'h14d: ascii <= "P";
            9'h015: ascii <= "q";  9'h115: ascii <= "Q";
            9'h02d: ascii <= "r";  9'h12d: ascii <= "R";
            9'h01b: ascii <= "s";  9'h11b: ascii <= "S";
            9'h02c: ascii <= "t";  9'h12c: ascii <= "T";
            9'h03c: ascii <= "u";  9'h13c: ascii <= "U";
            9'h02a: ascii <= "v";  9'h12a: ascii <= "V";
            9'h01d: ascii <= "w";  9'h11d: ascii <= "W";
            9'h022: ascii <= "x";  9'h122: ascii <= "X";
            9'h035: ascii <= "y";  9'h135: ascii <= "Y";
            9'h01a: ascii <= "z";  9'h11a: ascii <= "Z";
            9'h041: ascii <= ",";  9'h141: ascii <= "<";
            9'h049: ascii <= ".";  9'h149: ascii <= ">";
            9'h04a: ascii <= "/";  9'h14a: ascii <= "?";
            9'h04e: ascii <= "-";  9'h14e: ascii <= "_";
            9'h055: ascii <= "=";  9'h155: ascii <= "+";
            9'h054: ascii <= "[";  9'h154: ascii <= "{";
            9'h05b: ascii <= "]";  9'h15b: ascii <= "}";
            9'h00e: ascii <= "`";  9'h10e: ascii <= "~";
            9'h05d: ascii <= 8'h5c; 9'h15d: ascii <= "|";
            9'h029: ascii <= " ";
            default: ascii <= 8'h00;
        endcase
    end
endmodule

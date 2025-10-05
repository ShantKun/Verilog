module barrel_shifter #(parameter Data_Width = 8)(
    input wire clk,
    input wire rst_n,
    input wire [Data_Width-1:0] data_in,
    input wire [$clog2(Data_Width)-1:0] shift_amount,
    input wire [1:0] shift_type,

    output reg [Data_Width-1:0] data_out
);

localparam LSL = 2'b00;
localparam LSR = 2'b01;
localparam ASR = 2'b10;
localparam ROR = 2'b11;

wire [Data_Width-1:0] data_out_next;

wire [Data_Width-1:0] stage_out [0:$clog2(Data_Width)];
assign stage_out[0] = data_in;

genvar i;
generate
    for(i = 0; i < $clog2(Data_Width); i = i + 1) begin:STAGES

    localparam Shift_val = 1 << i;

   reg [Data_Width-1:0] shifted_val;

    always @(*) begin
        case(shift_type)
        LSL:
            shifted_val = {stage_out[i][Data_Width-Shift_val-1:0],{Shift_val{1'b0}}};
        LSR:
            shifted_val = {{Shift_val{1'b0}},stage_out[i][Data_Width-1:Shift_val]};
        ASR: // Arithmetic Shift Right - Fills with the MSB (sign bit)
            shifted_val = {{Shift_val{stage_out[i][Data_Width-1]}}, stage_out[i][Data_Width-1:Shift_val]};
        ROR: // Rotate Right - Wraps the shifted bits around
            shifted_val = {stage_out[i][Shift_val-1:0], stage_out[i][Data_Width-1:Shift_val]};
        default: // Default case to prevent latches
            shifted_val = stage_out[i];
        endcase
    end
    assign stage_out[i+1] = shift_amount[i] ? shifted_val : stage_out[i];
    end
endgenerate

assign data_out_next = stage_out[$clog2(Data_Width)];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        data_out <= {Data_Width{1'b0}};
    end else begin
        data_out <= data_out_next;
    end
end
endmodule

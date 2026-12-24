`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/12/2026 12:01:45 PM
// Design Name: 
// Module Name: splicer_gpio_config
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module splicer_gpio_config #(
    parameter int MAX_DEPTH = 1024
)(
    input  logic clk,
    input  logic rst_n,
    input  logic [$clog2(MAX_DEPTH+1)-1:0] count,
    input  logic [1:0] quadrant,
    input  logic [3:0] switch,
    input  logic in_quad_reset_out,
    output logic out_quad_reset_out,
    output logic [3:0] leds,
    output logic [3:0] header
);
    // Fifo inputs and outputs
    logic [1:0] quad, quad_out;
    logic fifo_valid;

    streaming_depth_fifo #(
        .MAX_DEPTH(MAX_DEPTH)
    ) sync_pulse_fifo (
        .clk(clk),
        .rst_n(rst_n),
        .depth(count),

        .wr_data(quad),

        .rd_data(quad_out),
        .rd_valid(fifo_valid)
    );

    always_comb begin
        quad = quadrant + switch[1:0];

        if(count == '0) begin
            leds[0] = (quad == 2'b00) ? 1'b1 : 1'b0;
            leds[1] = (quad == 2'b01) ? 1'b1 : 1'b0;
            leds[2] = (quad == 2'b10) ? 1'b1 : 1'b0;
            leds[3] = (quad == 2'b11) ? 1'b1 : 1'b0;
        end else begin
            if(fifo_valid) begin
                leds[0] = (quad_out == 2'b00) ? 1'b1 : 1'b0;
                leds[1] = (quad_out == 2'b01) ? 1'b1 : 1'b0;
                leds[2] = (quad_out == 2'b10) ? 1'b1 : 1'b0;
                leds[3] = (quad_out == 2'b11) ? 1'b1 : 1'b0;
            end else begin
                leds[3:0] = 4'b0;
            end
        end

        header[0] = leds[0];
        header[1] = leds[1];
        header[2] = leds[2];
        header[3] = leds[3];
    end

    assign out_quad_reset_out = in_quad_reset_out;

endmodule

// -----------------------------------------------------------------------------
// streaming_depth_fifo
//
// Always-enabled streaming FIFO (a delay line) with runtime-adjustable depth.
//
//  * No read/write enables: every clock cycle one new 2-bit item enters stage 0
//    and every item advances one stage. The item at the head (stage depth-1)
//    is presented on rd_data every cycle and is popped implicitly on the next
//    clock edge.
//  * All MAX_DEPTH stages are instantiated up front; only stages
//    [0 .. depth-1] are active.
//
// Depth changes:
//  * depth increases: the new stages lie beyond the old head, i.e. in FRONT of
//    the oldest item, and are bubbles (valid = 0). The output therefore shows
//    (new_depth - old_depth) bubbles before the oldest item reaches the new
//    head. No data is lost.
//  * depth decreases: stages >= new depth (the ones holding the OLDEST
//    contents) are removed and their contents are discarded. Newer items in the
//    remaining stages are preserved.
//
// Other notes:
//  * depth is clamped to [1, MAX_DEPTH].
//  * rd_valid = 0 means the head holds a bubble (after reset, or after a depth
//    increase) rather than real data.
//  * In steady state, an item written at cycle t appears at rd_data at cycle
//    t + depth - 1 (depth = 1 is a combinational-free single register stage
//    where rd_data is the item written on the previous cycle).
// -----------------------------------------------------------------------------
module streaming_depth_fifo #(
  parameter int MAX_DEPTH = 16
) (
  input  logic                           clk,
  input  logic                           rst_n,

  // Runtime depth select (clamped to 1..MAX_DEPTH)
  input  logic [$clog2(MAX_DEPTH+1)-1:0] depth,

  // Streaming input: a new item is accepted every cycle
  input  logic [1:0]                     wr_data,

  // Streaming output: head item, presented every cycle
  output logic [1:0]                     rd_data,
  output logic                           rd_valid   // 0 => bubble at head
);

  // ---------------------------------------------------------------------------
  // Storage: all registers instantiated up front
  // ---------------------------------------------------------------------------
  logic [1:0] data  [MAX_DEPTH];
  logic       valid [MAX_DEPTH];

  // ---------------------------------------------------------------------------
  // Effective depth / head index
  // ---------------------------------------------------------------------------
  int unsigned depth_eff;
  int unsigned head;

  always_comb begin
    if (depth == '0)            depth_eff = 1;
    else if (depth > MAX_DEPTH) depth_eff = MAX_DEPTH;
    else                        depth_eff = depth;
    head = depth_eff - 1;
  end

  // ---------------------------------------------------------------------------
  // Outputs: head of the active region
  // ---------------------------------------------------------------------------
  assign rd_data  = data[head];
  assign rd_valid = valid[head];

  // ---------------------------------------------------------------------------
  // State update: every active stage shifts forward every cycle.
  // Stages at or beyond the (new) depth are cleared, which discards the oldest
  // contents on a depth decrease and guarantees newly enabled stages start as
  // bubbles on a depth increase.
  // ---------------------------------------------------------------------------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (int i = 0; i < MAX_DEPTH; i++) begin
        valid[i] <= 1'b0;
        data[i]  <= '0;
      end
    end else begin
      for (int i = 0; i < MAX_DEPTH; i++) begin
        if (i >= int'(depth_eff)) begin
          valid[i] <= 1'b0;
          data[i]  <= '0;
        end else if (i == 0) begin
          valid[0] <= 1'b1;
          data[0]  <= wr_data;
        end else begin
          valid[i] <= valid[i-1];
          data[i]  <= data[i-1];
        end
      end
    end
  end

endmodule

`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 05:36:27 PM
// Design Name: 
// Module Name: skew_buttons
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


module skew_buttons
    #(parameter LIMIT = 1_000_000)
    (
        input logic up_button,
        input logic down_button,
        input logic rst_n,
        input logic clk,
        output logic [10:0] count
    );

    logic [19:0] up_cnt, down_cnt;
    logic up_db, up_db_q, down_db, down_db_q;
    logic can_go_up, can_go_down;
    logic c_up_button, c_down_button;
    logic c_up_button_1, c_down_button_1;

    always_ff @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            c_up_button <= 0;
            c_down_button <= 0;
            c_up_button_1 <= 0;
            c_down_button_1 <= 0;
        end else begin
            c_up_button <= up_button;
            c_up_button_1 <=  c_up_button;
            c_down_button   <=  down_button;
            c_down_button_1 <=  c_down_button;
        end
    end

    always_ff @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            up_db <= 0;
            up_cnt <= 0;
            up_db_q <= 0;
        end else begin
            if(c_up_button_1 == up_db) up_cnt <= 0;
            else if(up_cnt == LIMIT) up_db <= c_up_button_1;
            else up_cnt <= up_cnt + 1;
            up_db_q <= up_db;
        end
    end

    always_ff @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            down_db <= 0;
            down_cnt <= 0;
            down_db_q <= 0;
        end else begin
            if(c_down_button_1 == down_db) down_cnt <= 0;
            else if(down_cnt == LIMIT) down_db <= c_down_button_1;
            else down_cnt <= down_cnt + 1;
            down_db_q <= down_db;
        end
    end

    assign can_go_up = up_db & ~up_db_q;
    assign can_go_down = down_db & ~down_db_q;

    always_ff @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            count <= 11'd0;
        end else begin
            if(can_go_up && count < 11'd100) begin
                count <= count + 1;
            end
            else if(can_go_down && count > 11'd0) begin
                count <= count - 1;
            end
        end
    end
endmodule

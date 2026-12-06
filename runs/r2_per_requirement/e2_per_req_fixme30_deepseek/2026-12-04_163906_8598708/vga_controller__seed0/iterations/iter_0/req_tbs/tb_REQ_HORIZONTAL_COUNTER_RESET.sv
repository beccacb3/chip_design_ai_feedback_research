`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_COUNTER_RESET;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Testbench local signals
    reg [10:0] expected_hc;
    reg expected_vsenable;
    reg expected_vga_hs;
    
    // Task to check reset behavior
    task check_reset_state;
        input [10:0] expected_hc_val;
        input expected_vsenable_val;
        input expected_vga_hs_val;
        begin
            // Sample after clock edge to avoid races
            @(negedge clk_50);
            if (dut.hc !== expected_hc_val) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc = %0d, expected %0d", dut.hc, expected_hc_val);
            end
            if (dut.vsenable !== expected_vsenable_val) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable = %0b, expected %0b", dut.vsenable, expected_vsenable_val);
            end
            if (VGA_HS !== expected_vga_hs_val) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS = %0b, expected %0b", VGA_HS, expected_vga_hs_val);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for reset to take effect
        #50;
        
        // Check reset state
        check_reset_state(11'd0, 1'b0, 1'b1);
        
        // Keep reset active and check multiple clock cycles
        repeat (5) begin
            @(negedge clk_50);
            check_reset_state(11'd0, 1'b0, 1'b1);
        end
        
        // Test with reset released
        reset_n = 1;
        #20;
        
        // Verify counter starts incrementing after reset release
        @(negedge clk_50);
        if (dut.hc !== 11'd1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc did not increment after reset release, hc = %0d", dut.hc);
        end
        
        // Re-apply reset to verify it clears counter again
        reset_n = 0;
        #50;
        
        // Check reset state again
        check_reset_state(11'd0, 1'b0, 1'b1);
        
        // Verify counter remains at 0 while reset is held
        repeat (3) begin
            @(negedge clk_50);
            check_reset_state(11'd0, 1'b0, 1'b1);
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Simulation timeout");
    end

endmodule

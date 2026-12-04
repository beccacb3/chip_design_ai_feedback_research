`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_COUNTER_RESET;
    // DUT signals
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
    
    // Internal signals to check
    reg [10:0] hc_check;
    reg vsenable_check;
    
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
    
    // Monitor internal signals (using hierarchical reference)
    always @(posedge clk_50) begin
        hc_check = dut.hc;
        vsenable_check = dut.vsenable;
    end
    
    // Test task
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles
            @(posedge clk_50);
            @(posedge clk_50);
            @(posedge clk_50);
            
            // Check hc is cleared to 0
            if (hc_check !== 0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc not cleared to 0 during reset, got %0d", hc_check);
            end
            
            // Check VGA_HS is deasserted (set to 1)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted during reset, got %b", VGA_HS);
            end
            
            // Check vsenable is cleared to 0
            if (vsenable_check !== 0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable not cleared to 0 during reset, got %0d", vsenable_check);
            end
            
            // Additional check: read_addr should also be 0 during reset
            if (read_addr !== 0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr not cleared to 0 during reset, got %0d", read_addr);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial stabilization
        #100;
        
        // Run reset active test
        check_reset_active();
        
        // Release reset and verify normal operation resumes
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        
        // Verify hc starts counting after reset release
        if (hc_check !== 0 && hc_check !== 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc should be 0 or 1 after reset release, got %0d", hc_check);
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Test timeout");
    end

endmodule

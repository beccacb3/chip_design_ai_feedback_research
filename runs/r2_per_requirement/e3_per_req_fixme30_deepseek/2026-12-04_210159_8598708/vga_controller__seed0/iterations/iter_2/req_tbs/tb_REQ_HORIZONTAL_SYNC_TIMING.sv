`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_SYNC_TIMING;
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
    
    // Testbench control
    integer hc_count;
    integer error_count;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Clock generation: 50MHz => 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check VGA_HS at specific hc values
    // Samples on rising edge of clk_50 (which is rising edge of clk_25)
    // with a small delay to allow combinational logic to settle
    task check_hs_state;
        input integer hc_value;
        input expected_hs;
        input string scenario;
        begin
            // Wait for hc to reach target value
            wait (dut.hc == hc_value);
            // Wait for rising edge of clk_50 (clk_25 rising edge)
            @(posedge clk_50);
            #1;
            if (VGA_HS !== expected_hs) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] %s: hc=%0d, expected VGA_HS=%0b, got %0b", 
                       scenario, hc_value, expected_hs, VGA_HS);
            end
        end
    endtask
    
    // Task to check vsenable at line end
    task check_vsenable;
        input integer hc_value;
        input expected_vsenable;
        input string scenario;
        begin
            // Wait for hc to reach target value
            wait (dut.hc == hc_value);
            // Wait for rising edge of clk_50 (clk_25 rising edge)
            @(posedge clk_50);
            #1;
            if (dut.vsenable !== expected_vsenable) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] %s: hc=%0d, expected vsenable=%0b, got %0b",
                       scenario, hc_value, expected_vsenable, dut.vsenable);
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
        error_count = 0;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first clock edge after reset
        @(posedge clk_50);
        #1;
        
        // Test 1: Visible region (hc < 640)
        check_hs_state(0, 1'b1, "visible_region_start");
        check_hs_state(100, 1'b1, "visible_region_mid");
        check_hs_state(639, 1'b1, "visible_region_end");
        
        // Test 2: Front porch (640 <= hc < 656)
        check_hs_state(640, 1'b1, "front_porch_start");
        check_hs_state(648, 1'b1, "front_porch_mid");
        check_hs_state(655, 1'b1, "front_porch_end");
        
        // Test 3: Sync pulse (656 <= hc < 752)
        check_hs_state(656, 1'b0, "sync_pulse_start");
        check_hs_state(700, 1'b0, "sync_pulse_mid");
        check_hs_state(751, 1'b0, "sync_pulse_end");
        
        // Test 4: Back porch (752 <= hc < 800)
        check_hs_state(752, 1'b1, "back_porch_start");
        check_hs_state(775, 1'b1, "back_porch_mid");
        check_hs_state(799, 1'b1, "back_porch_end");
        
        // Test 5: Line end - hc resets to 0 and vsenable asserted
        // Wait for hc to reach 799
        wait (dut.hc == 799);
        @(posedge clk_50);
        #1;
        
        // Check vsenable is asserted at hc=799
        if (dut.vsenable !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vsenable not asserted at hc=799");
        end
        
        // Wait for hc to wrap to 0
        wait (dut.hc == 0);
        @(posedge clk_50);
        #1;
        
        // Check vsenable is deasserted after wrap
        if (dut.vsenable !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vsenable not deasserted after hc wrap");
        end
        
        // Test 6: Last back porch count (hc=799)
        // Verify VGA_HS is still high at the last count
        wait (dut.hc == 799);
        @(posedge clk_50);
        #1;
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count: VGA_HS not high at hc=799");
        end
        
        // Verify hc counter range (0 to 799)
        // Monitor for one full line period, sampling on rising edge
        begin
            integer max_hc;
            integer line_count;
            max_hc = 0;
            line_count = 0;
            // Sample hc for one full line period (800 cycles of 25MHz = 1600 cycles of 50MHz)
            repeat (1600) begin
                @(posedge clk_50);
                #1;
                if (dut.hc > max_hc) max_hc = dut.hc;
                if (dut.hc == 799) line_count++;
            end
            if (max_hc > 799) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc counter exceeded 799, max=%0d", max_hc);
            end
            if (line_count != 1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=799 observed %0d times in one line, expected 1", line_count);
            end
        end
        
        // Verify hc resets to 0 after 799
        wait (dut.hc == 799);
        @(posedge clk_50);
        #1;
        if (dut.hc !== 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc did not reset to 0 after 799, got %0d", dut.hc);
        end
        
        // Additional check: Verify vsenable is only asserted at hc=799
        // Monitor vsenable for one full line
        begin
            integer vsenable_count;
            vsenable_count = 0;
            repeat (1600) begin
                @(posedge clk_50);
                #1;
                if (dut.vsenable) vsenable_count++;
            end
            if (vsenable_count != 1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] vsenable asserted %0d times in one line, expected 1", vsenable_count);
            end
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end
    
endmodule

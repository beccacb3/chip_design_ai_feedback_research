`timescale 1ns/1ps

module tb_REQ_READ_ADDR_GENERATION;
    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS, VGA_HS;
    wire [10:0] read_addr;
    
    // Testbench control
    integer hc_count;
    integer vc_count;
    integer clk_25_count;
    integer expected_addr;
    integer expected_vid;
    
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
    
    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check read_addr and vid_data behavior
    task check_read_addr;
        input integer hc_val;
        input integer vc_val;
        begin
            // Sample after DUT settles (after 25MHz clock edge)
            @(posedge clk_50);
            #1;
            
            // Calculate expected values
            if (hc_val < 400 && vc_val < 480) begin
                expected_addr = hc_val/10 + (vc_val/10)*48;
                expected_vid = 10;
            end else begin
                expected_addr = 0;
                expected_vid = 12'b101010101010;
            end
            
            // Check read_addr
            if (read_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=%0d,vc=%0d: expected %0d, got %0d", 
                       hc_val, vc_val, expected_addr, read_addr);
            end
            
            // Check vid_data through VGA outputs
            if (expected_vid == 10) begin
                if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd10) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'd10, got R=%0d G=%0d B=%0d",
                           hc_val, vc_val, VGA_R, VGA_G, VGA_B);
                end
            end else begin
                if (VGA_R !== 4'd10 || VGA_G !== 4'd10 || VGA_B !== 4'd10) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'b101010101010, got R=%0d G=%0d B=%0d",
                           hc_val, vc_val, VGA_R, VGA_G, VGA_B);
                end
            end
        end
    endtask
    
    // Task to advance DUT by one 25MHz clock cycle
    task advance_25mhz;
        begin
            @(posedge clk_50);
            #1;
            @(posedge clk_50);
            #1;
            clk_25_count = clk_25_count + 1;
            
            // Update internal counters
            hc_count = hc_count + 1;
            if (hc_count == 800) begin
                hc_count = 0;
                vc_count = vc_count + 1;
                if (vc_count == 525) begin
                    vc_count = 0;
                end
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset_n = 0;
            hc_count = 0;
            vc_count = 0;
            clk_25_count = 0;
            @(posedge clk_50);
            #1;
            reset_n = 1;
            @(posedge clk_50);
            #1;
            // Wait for first 25MHz clock edge
            @(posedge clk_50);
            #1;
            clk_25_count = 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;
        hc_count = 0;
        vc_count = 0;
        clk_25_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: read_addr_active - positions within visible area
        // Test at hc=0, vc=0 (start of frame)
        check_read_addr(0, 0);
        
        // Test at hc=10, vc=0
        // Advance 10 cycles to reach hc=10
        repeat(10) advance_25mhz();
        check_read_addr(10, 0);
        
        // Test at hc=20, vc=0
        repeat(10) advance_25mhz();
        check_read_addr(20, 0);
        
        // Test at hc=390, vc=0 (last column in first row)
        repeat(370) advance_25mhz();
        check_read_addr(390, 0);
        
        // Test at hc=0, vc=10 (second row)
        // Advance to end of current line (410 cycles to hc=800)
        repeat(410) advance_25mhz();
        // Now at hc=0, vc=1
        // Advance 9 more lines to reach vc=10
        repeat(9*800) advance_25mhz();
        check_read_addr(0, 10);
        
        // Test at hc=10, vc=10
        repeat(10) advance_25mhz();
        check_read_addr(10, 10);
        
        // Test at hc=390, vc=470 (last visible position)
        // Advance to end of current line (790 cycles to hc=800)
        repeat(790) advance_25mhz();
        // Now at hc=0, vc=11
        // Advance 459 more lines to reach vc=470
        repeat(459*800) advance_25mhz();
        // Now at hc=0, vc=470
        // Advance 390 cycles to reach hc=390
        repeat(390) advance_25mhz();
        check_read_addr(390, 470);
        
        // Test 2: read_addr_inactive - positions outside visible area
        // Test at hc=400, vc=470 (first pixel after visible area)
        repeat(10) advance_25mhz();
        check_read_addr(400, 470);
        
        // Test at hc=0, vc=480 (first line after visible area)
        // Advance to end of current line (400 cycles to hc=800)
        repeat(400) advance_25mhz();
        // Now at hc=0, vc=471
        // Advance 9 more lines to reach vc=480
        repeat(9*800) advance_25mhz();
        check_read_addr(0, 480);
        
        // Test at hc=400, vc=480 (corner case)
        repeat(400) advance_25mhz();
        check_read_addr(400, 480);
        
        // Test at hc=799, vc=524 (end of frame)
        // Advance to end of current line (400 cycles to hc=800)
        repeat(400) advance_25mhz();
        // Now at hc=0, vc=481
        // Advance 43 more lines to reach vc=524
        repeat(43*800) advance_25mhz();
        // Now at hc=0, vc=524
        // Advance 799 cycles to reach hc=799
        repeat(799) advance_25mhz();
        check_read_addr(799, 524);
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end
    
endmodule

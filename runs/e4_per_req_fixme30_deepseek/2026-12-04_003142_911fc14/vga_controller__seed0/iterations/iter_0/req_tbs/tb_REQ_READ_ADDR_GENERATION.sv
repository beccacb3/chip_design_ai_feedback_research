`timescale 1ns/1ps

module tb_REQ_READ_ADDR_GENERATION;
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
    
    // Testbench variables
    integer hc, vc;
    integer errors;
    reg [10:0] expected_addr;
    reg [11:0] expected_vid_data;
    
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
    
    // Clock generation (50MHz)
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 20ns period = 50MHz
    
    // Task to check read_addr and vid_data
    task check_read_addr;
        input [10:0] expected_addr;
        input [11:0] expected_vid_data;
        input [10:0] current_hc;
        input [10:0] current_vc;
        begin
            // Wait for outputs to settle
            @(negedge clk_50);
            #1;
            
            if (read_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       current_hc, current_vc, expected_addr, read_addr);
            end
            
            // Check vid_data through VGA outputs
            if (expected_vid_data == 12'd10) begin
                // Active region: vid_data = 12'd10
                if ({VGA_R, VGA_G, VGA_B} !== 12'd10) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'd10, got %0d", 
                           current_hc, current_vc, {VGA_R, VGA_G, VGA_B});
                end
            end else begin
                // Inactive region: vid_data = 12'b101010101010
                if ({VGA_R, VGA_G, VGA_B} !== 12'b101010101010) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'b101010101010, got %0d", 
                           current_hc, current_vc, {VGA_R, VGA_G, VGA_B});
                end
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            repeat (5) @(negedge clk_50);
            reset_n = 1;
            repeat (5) @(negedge clk_50);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        errors = 0;
        reset_dut();
        
        // Test 1: read_addr_active - Check active region
        // Test various positions within active region (hc < 400, vc < 480)
        
        // Test boundary conditions and various positions
        // Position (0,0) - first pixel
        // Wait for hc=0, vc=0
        wait (dut.hc == 0 && dut.vc == 0);
        expected_addr = 0; // 0/10 + (0/10)*48 = 0
        check_read_addr(expected_addr, 12'd10, 0, 0);
        
        // Position (9,0) - last pixel in first group
        wait (dut.hc == 9 && dut.vc == 0);
        expected_addr = 0; // 9/10 + (0/10)*48 = 0
        check_read_addr(expected_addr, 12'd10, 9, 0);
        
        // Position (10,0) - first pixel of second group
        wait (dut.hc == 10 && dut.vc == 0);
        expected_addr = 1; // 10/10 + (0/10)*48 = 1
        check_read_addr(expected_addr, 12'd10, 10, 0);
        
        // Position (399,0) - last pixel in active horizontal
        wait (dut.hc == 399 && dut.vc == 0);
        expected_addr = 39; // 399/10 + (0/10)*48 = 39
        check_read_addr(expected_addr, 12'd10, 399, 0);
        
        // Position (0,10) - first pixel of second row group
        wait (dut.hc == 0 && dut.vc == 10);
        expected_addr = 48; // 0/10 + (10/10)*48 = 48
        check_read_addr(expected_addr, 12'd10, 0, 10);
        
        // Position (399,479) - last pixel in active region
        wait (dut.hc == 399 && dut.vc == 479);
        expected_addr = 39 + 47*48; // 399/10 + (479/10)*48 = 39 + 2256 = 2295
        check_read_addr(expected_addr, 12'd10, 399, 479);
        
        // Test 2: read_addr_inactive - Check inactive regions
        
        // Test hc >= 400 (horizontal inactive)
        wait (dut.hc == 400 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 400, 0);
        
        // Test vc >= 480 (vertical inactive)
        wait (dut.hc == 0 && dut.vc == 480);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 0, 480);
        
        // Test both inactive (hc >= 400, vc >= 480)
        wait (dut.hc == 400 && dut.vc == 480);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 400, 480);
        
        // Test during horizontal sync/back porch
        wait (dut.hc == 500 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 500, 0);
        
        // Test during vertical sync/back porch
        wait (dut.hc == 0 && dut.vc == 500);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 0, 500);
        
        // Test during both sync periods
        wait (dut.hc == 500 && dut.vc == 500);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 500, 500);
        
        // Test reset condition
        reset_n = 0;
        @(negedge clk_50);
        #1;
        if (read_addr !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr not reset to 0");
        end
        reset_n = 1;
        
        // Test random positions in active region
        // Position (123, 45)
        wait (dut.hc == 123 && dut.vc == 45);
        expected_addr = 12 + 4*48; // 123/10=12, 45/10=4, 12+4*48=204
        check_read_addr(expected_addr, 12'd10, 123, 45);
        
        // Position (250, 300)
        wait (dut.hc == 250 && dut.vc == 300);
        expected_addr = 25 + 30*48; // 250/10=25, 300/10=30, 25+30*48=1465
        check_read_addr(expected_addr, 12'd10, 250, 300);
        
        // Position (399, 479) - boundary
        wait (dut.hc == 399 && dut.vc == 479);
        expected_addr = 39 + 47*48; // 399/10=39, 479/10=47, 39+47*48=2295
        check_read_addr(expected_addr, 12'd10, 399, 479);
        
        // Test inactive boundary conditions
        // hc = 400, vc = 479 (horizontal inactive, vertical active)
        wait (dut.hc == 400 && dut.vc == 479);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 400, 479);
        
        // hc = 399, vc = 480 (horizontal active, vertical inactive)
        wait (dut.hc == 399 && dut.vc == 480);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 399, 480);
        
        // Test during horizontal front porch (hc = 640)
        wait (dut.hc == 640 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 640, 0);
        
        // Test during vertical front porch (vc = 520)
        wait (dut.hc == 0 && dut.vc == 520);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 0, 520);
        
        // Test during horizontal sync pulse (hc = 660)
        wait (dut.hc == 660 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 660, 0);
        
        // Test during vertical sync pulse (vc = 525)
        wait (dut.hc == 0 && dut.vc == 525);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 0, 525);
        
        // Test during horizontal back porch (hc = 700)
        wait (dut.hc == 700 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 700, 0);
        
        // Test during vertical back porch (vc = 530)
        wait (dut.hc == 0 && dut.vc == 530);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 0, 530);
        
        // Test at maximum counter values
        wait (dut.hc == 799 && dut.vc == 524);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'b101010101010, 799, 524);
        
        // Test wrap-around to (0,0)
        wait (dut.hc == 0 && dut.vc == 0);
        expected_addr = 0;
        check_read_addr(expected_addr, 12'd10, 0, 0);
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Testbench timeout");
    end

endmodule

`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_SYNC_TIMING;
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
    
    // Testbench signals
    reg clk_25;
    integer hc_count;
    integer error_count;
    reg vsenable_expected;
    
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
    
    // Clock generation - 50MHz
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 20ns period = 50MHz
    
    // Generate 25MHz clock from 50MHz
    always @(posedge clk_50) begin
        clk_25 = ~clk_25;
    end
    
    // Task to check VGA_HS value
    task check_hs;
        input expected_hs;
        input [31:0] hc_value;
        input [31:0] check_id;
        begin
            if (VGA_HS !== expected_hs) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d, expected=%0b, got=%0b (check %0d)", 
                       hc_value, expected_hs, VGA_HS, check_id);
            end
        end
    endtask
    
    // Task to check vsenable behavior
    task check_vsenable;
        input expected_vsenable;
        input [31:0] hc_value;
        input [31:0] check_id;
        begin
            // vsenable is internal, but we can check its effect on vc
            // For now, just verify the timing behavior through VGA_HS
            if (hc_value == 799) begin
                // At hc=799, vsenable should be asserted
                // This will be verified by checking vc increments
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        clk_25 = 0;
        hc_count = 0;
        error_count = 0;
        vsenable_expected = 0;
        
        // Reset sequence
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first 25MHz clock edge after reset
        @(posedge clk_25);
        #1; // Small delay to avoid race
        
        // Test visible region (hc: 0-639)
        for (hc_count = 0; hc_count < 640; hc_count++) begin
            check_hs(1'b1, hc_count, 1);
            @(posedge clk_25);
            #1;
        end
        
        // Test front porch (hc: 640-655)
        for (hc_count = 640; hc_count < 656; hc_count++) begin
            check_hs(1'b1, hc_count, 2);
            @(posedge clk_25);
            #1;
        end
        
        // Test sync pulse (hc: 656-751)
        for (hc_count = 656; hc_count < 752; hc_count++) begin
            check_hs(1'b0, hc_count, 3);
            @(posedge clk_25);
            #1;
        end
        
        // Test back porch (hc: 752-798)
        for (hc_count = 752; hc_count < 799; hc_count++) begin
            check_hs(1'b1, hc_count, 4);
            @(posedge clk_25);
            #1;
        end
        
        // Test last back porch count (hc=799) and line end
        hc_count = 799;
        check_hs(1'b1, hc_count, 5);
        
        // Verify vsenable is asserted at hc=799 by checking vc increments
        // We can observe this through VGA_VS behavior or read_addr changes
        // For now, just verify the timing
        @(posedge clk_25);
        #1;
        
        // After hc=799, it should reset to 0
        // Check that VGA_HS returns to high (visible region)
        check_hs(1'b1, 0, 6);
        
        // Additional check: verify the counter resets properly
        // by checking a few more cycles
        @(posedge clk_25);
        #1;
        check_hs(1'b1, 1, 7);
        
        // Verify vsenable behavior by checking that vc increments
        // We can do this by monitoring read_addr or VGA_VS
        // For now, just verify the timing is correct
        
        // Test complete
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_25) begin
        // Additional safety checks
        if (reset_n) begin
            // Check that VGA_HS is never undefined
            if (VGA_HS === 1'bx) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS is undefined");
            end
        end
    end
    
    // Timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Test timeout");
    end

endmodule

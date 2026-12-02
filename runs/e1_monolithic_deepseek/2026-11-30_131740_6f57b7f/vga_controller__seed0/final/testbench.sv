`timescale 1ns/1ps

module tb_vga_controller;

// DUT interface signals
logic reset_n;
logic clk_50;
logic [8:0] SW;
logic [2:0] pixel;
logic [2:0] read_data;
logic [3:0] VGA_R;
logic [3:0] VGA_G;
logic [3:0] VGA_B;
logic [9:0] LEDR;
logic VGA_VS;
logic VGA_HS;
logic [10:0] read_addr;

// Testbench control
logic clk_25_ref;
logic [10:0] hc_ref;
logic [10:0] vc_ref;
logic vsenable_ref;
logic vidon_ref;
logic [3:0] VGA_R_ref, VGA_G_ref, VGA_B_ref;
logic VGA_HS_ref, VGA_VS_ref;
logic [10:0] read_addr_ref;
logic [9:0] LEDR_ref;
logic reset_done;

// Clock generation
initial clk_50 = 0;
always #10 clk_50 = ~clk_50; // 50MHz clock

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

// Reference model - synchronized with DUT clock division
always @(posedge clk_50 or negedge reset_n) begin
    if (!reset_n) begin
        clk_25_ref <= 0;
        hc_ref <= 0;
        vc_ref <= 0;
        vsenable_ref <= 0;
        vidon_ref <= 0;
        VGA_R_ref <= 0;
        VGA_G_ref <= 0;
        VGA_B_ref <= 0;
        VGA_HS_ref <= 1;
        VGA_VS_ref <= 1;
        read_addr_ref <= 0;
        LEDR_ref <= 0;
        reset_done <= 0;
    end else begin
        // Clock division - toggle on each posedge
        clk_25_ref <= ~clk_25_ref;
        reset_done <= 1;
        
        // LEDR reflects SW and reset_n
        LEDR_ref <= {reset_n, SW};
        
        // Process on rising edge of clk_25
        if (clk_25_ref) begin
            // Horizontal counter
            if (hc_ref == 799) begin
                hc_ref <= 0;
                vsenable_ref <= 1;
            end else begin
                hc_ref <= hc_ref + 1;
                vsenable_ref <= 0;
            end
            
            // Vertical counter
            if (vsenable_ref) begin
                if (vc_ref == 524) begin
                    vc_ref <= 0;
                end else begin
                    vc_ref <= vc_ref + 1;
                end
            end
            
            // Horizontal sync
            if (hc_ref >= 656 && hc_ref < 752)
                VGA_HS_ref <= 0;
            else
                VGA_HS_ref <= 1;
            
            // Vertical sync
            if (vc_ref >= 490 && vc_ref < 492)
                VGA_VS_ref <= 0;
            else
                VGA_VS_ref <= 1;
            
            // Visible region
            vidon_ref <= (hc_ref < 640) && (vc_ref < 480);
            
            // Read address
            if (vidon_ref)
                read_addr_ref <= (vc_ref * 640) + hc_ref;
            else
                read_addr_ref <= 0;
            
            // Pixel data generation
            if (vidon_ref) begin
                if (hc_ref < 80)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'hF00;
                else if (hc_ref < 160)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'h0F0;
                else if (hc_ref < 240)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'h00F;
                else if (hc_ref < 320)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'hFF0;
                else if (hc_ref < 400)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'hF0F;
                else if (hc_ref < 480)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'h0FF;
                else if (hc_ref < 560)
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'hFFF;
                else
                    {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'h000;
            end else begin
                {VGA_R_ref, VGA_G_ref, VGA_B_ref} <= 12'h000;
            end
        end
    end
end

// Check task
task check_outputs(input string test_name);
    begin
        if (VGA_R !== VGA_R_ref || VGA_G !== VGA_G_ref || VGA_B !== VGA_B_ref) begin
            $fatal(1, "FAIL: %s - RGB mismatch: DUT=%h%h%h REF=%h%h%h at hc=%0d vc=%0d", 
                   test_name, VGA_R, VGA_G, VGA_B, VGA_R_ref, VGA_G_ref, VGA_B_ref, hc_ref, vc_ref);
        end
        if (VGA_HS !== VGA_HS_ref) begin
            $fatal(1, "FAIL: %s - HS mismatch: DUT=%b REF=%b at hc=%0d", test_name, VGA_HS, VGA_HS_ref, hc_ref);
        end
        if (VGA_VS !== VGA_VS_ref) begin
            $fatal(1, "FAIL: %s - VS mismatch: DUT=%b REF=%b at vc=%0d", test_name, VGA_VS, VGA_VS_ref, vc_ref);
        end
        if (read_addr !== read_addr_ref) begin
            $fatal(1, "FAIL: %s - read_addr mismatch: DUT=%0d REF=%0d at hc=%0d vc=%0d", 
                   test_name, read_addr, read_addr_ref, hc_ref, vc_ref);
        end
        if (LEDR !== LEDR_ref) begin
            $fatal(1, "FAIL: %s - LEDR mismatch: DUT=%b REF=%b", test_name, LEDR, LEDR_ref);
        end
    end
endtask

// Check reset state task - only checks while reset is asserted
task check_reset_state(input string test_name);
    begin
        if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0) begin
            $fatal(1, "FAIL: %s - RGB not zero", test_name);
        end
        if (VGA_HS !== 1 || VGA_VS !== 1) begin
            $fatal(1, "FAIL: %s - Sync signals not high", test_name);
        end
        if (read_addr !== 0) begin
            $fatal(1, "FAIL: %s - read_addr not zero", test_name);
        end
        if (LEDR !== 0) begin
            $fatal(1, "FAIL: %s - LEDR not zero", test_name);
        end
    end
endtask

// Wait for DUT to settle after reset
task wait_for_reset_settle();
    begin
        // Wait for at least 2 full clk_25 periods (80ns) to ensure DUT has processed reset
        #80;
        // Wait for a rising edge of clk_50 that corresponds to clk_25 edge
        @(posedge clk_50);
        #1; // Small delay to avoid race
    end
endtask

// Main test sequence
initial begin
    // Initialize inputs
    reset_n = 0;
    SW = 9'b0;
    pixel = 3'b0;
    read_data = 3'b0;
    
    // Hold reset for multiple clock cycles to allow DUT to initialize
    #100; // Wait for 2 full 50MHz clock cycles (100ns)
    
    // Test 1: Check reset state while reset is still asserted
    wait_for_reset_settle();
    check_reset_state("Reset state");
    
    // Release reset
    reset_n = 1;
    // Wait for DUT to process reset release
    wait_for_reset_settle();
    
    // Test 2: Test with different SW values
    SW = 9'b101010101;
    #40;
    check_outputs("SW test 1");
    
    SW = 9'b010101010;
    #40;
    check_outputs("SW test 2");
    
    SW = 9'b111111111;
    #40;
    check_outputs("SW test 3");
    
    // Test 3: Test pixel and read_data inputs
    pixel = 3'b101;
    read_data = 3'b110;
    #40;
    check_outputs("Input test");
    
    // Test 4: Run for multiple frames
    #2000; // Run for 2 microseconds
    check_outputs("Frame test");
    
    // Test 5: Test reset during operation
    reset_n = 0;
    #100; // Wait for DUT to process reset
    wait_for_reset_settle();
    check_reset_state("Reset during operation");
    
    // Release reset and continue
    reset_n = 1;
    wait_for_reset_settle();
    check_outputs("Post-reset test");
    
    // Test 6: Run for complete frame (800*525 = 420000 cycles at 25MHz = 16.8ms)
    // We'll run for 17ms to cover at least one full frame
    #17000000;
    check_outputs("Full frame test");
    
    // Test 7: Test with different pixel/read_data combinations
    pixel = 3'b111;
    read_data = 3'b000;
    #40;
    check_outputs("Input combo 1");
    
    pixel = 3'b000;
    read_data = 3'b111;
    #40;
    check_outputs("Input combo 2");
    
    // Test 8: Test with all SW bits set
    SW = 9'b111111111;
    #40;
    check_outputs("All SW bits");
    
    // Test 9: Test with all SW bits clear
    SW = 9'b000000000;
    #40;
    check_outputs("No SW bits");
    
    // Test 10: Run for additional time to verify stability
    #1000000;
    check_outputs("Stability test");
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Continuous monitoring for unexpected behavior
always @(posedge clk_50) begin
    if (reset_n) begin
        // Check that hc doesn't exceed 799
        if (hc_ref > 799) begin
            $fatal(1, "FAIL: hc counter exceeded 799");
        end
        // Check that vc doesn't exceed 524
        if (vc_ref > 524) begin
            $fatal(1, "FAIL: vc counter exceeded 524");
        end
    end
end

endmodule

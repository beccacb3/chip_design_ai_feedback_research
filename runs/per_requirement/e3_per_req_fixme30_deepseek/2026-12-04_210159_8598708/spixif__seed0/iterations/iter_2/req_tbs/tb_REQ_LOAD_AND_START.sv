`timescale 1ns/1ps

module tb_REQ_LOAD_AND_START;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset and wait for idle state
    task apply_reset;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            // Wait for DUT to fully settle to idle state
            repeat (10) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check idle state (SS high, no transfer)
    task check_idle;
        begin
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when idle");
            end
            if (FRE !== 1'b0 || FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE/FWE should be low when idle");
            end
        end
    endtask
    
    // Task to check load behavior
    task check_load;
        input [8:0] td_value;
        input expected_dir;
        begin
            // Set up data
            TD = td_value;
            DAV = 1;
            
            // Wait for load to occur
            @(posedge Clk);
            #1;
            
            // Check SS asserted low
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low after load");
            end
            
            // Check direction bit captured via MOSI output
            // For MSB-first, first bit out is TD[7]
            // For LSB-first, first bit out is TD[0]
            if (LSB === 1'b0) begin
                if (MOSI !== td_value[7]) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] MOSI should be TD[7] for MSB-first");
                end
            end else begin
                if (MOSI !== td_value[0]) begin
                    $fatal(1, "FAIL: [REQ_LOAD_AND_START] MOSI should be TD[0] for LSB-first");
                end
            end
            
            DAV = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Task to complete a transfer and check results
    task complete_transfer;
        input [8:0] td_value;
        input expected_dir;
        input [7:0] miso_value;
        begin
            integer i;
            reg [7:0] expected_rd;
            reg [7:0] expected_mosi;
            
            // Set MISO data
            MISO = miso_value[0];
            
            // Wait for transfer to complete (8 bits)
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
                // Update MISO for next bit
                if (i < 7) MISO = miso_value[i+1];
            end
            
            // Check FWE asserted after transfer
            if (FWE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after transfer");
            end
            
            // Check received data
            expected_rd = miso_value;
            if (RD !== expected_rd) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD mismatch: expected %h, got %h", expected_rd, RD);
            end
            
            // Check SS returns high
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should return high after transfer");
            end
            
            // Check FRE asserted
            if (FRE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after transfer");
            end
            
            // Wait for FRE/FWE to deassert
            @(posedge Clk);
            #1;
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should deassert after one clock");
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should deassert after one clock");
            end
        end
    endtask
    
    // Test 1: new_data_available - basic load with MSB-first
    task test_new_data_available;
        begin
            $display("  Test: new_data_available");
            apply_reset;
            check_idle;
            
            // Test with MSB-first, mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 0 (write)
            check_load(9'b0_10101010, 0);
            
            // Complete transfer with known MISO data
            complete_transfer(9'b0_10101010, 0, 8'hA5);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b0_10101010, 0);
            complete_transfer(9'b0_10101010, 0, 8'h5A);
        end
    endtask
    
    // Test 2: load_with_read_bit - direction bit = 1
    task test_load_with_read_bit;
        begin
            $display("  Test: load_with_read_bit");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 1 (read)
            check_load(9'b1_10101010, 1);
            complete_transfer(9'b1_10101010, 1, 8'h3C);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b1_10101010, 1);
            complete_transfer(9'b1_10101010, 1, 8'hC3);
        end
    endtask
    
    // Test 3: load_with_write_bit - direction bit = 0
    task test_load_with_write_bit;
        begin
            $display("  Test: load_with_write_bit");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with direction bit = 0 (write)
            check_load(9'b0_01010101, 0);
            complete_transfer(9'b0_01010101, 0, 8'h0F);
            
            // Test with LSB-first
            apply_reset;
            check_idle;
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            check_load(9'b0_01010101, 0);
            complete_transfer(9'b0_01010101, 0, 8'hF0);
        end
    endtask
    
    // Test 4: idle_without_data - no load when DAV low
    task test_idle_without_data;
        begin
            $display("  Test: idle_without_data");
            apply_reset;
            check_idle;
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Keep DAV low, check SS stays high
            DAV = 0;
            #20;
            
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should stay high when DAV is low");
            end
            
            // Check no transfer started
            if (FRE !== 1'b0 || FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_LOAD_AND_START] No flags should be asserted when idle");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_LOAD_AND_START tests");
        
        // Run all tests
        test_new_data_available;
        test_load_with_read_bit;
        test_load_with_write_bit;
        test_idle_without_data;
        
        // All tests passed
        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LOAD_AND_START] Testbench timeout");
    end

endmodule

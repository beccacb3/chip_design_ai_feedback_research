`timescale 1ns/1ps

module tb_REQ_FIFO_WRITE_ENABLE;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE;
    wire [7:0] RD;
    wire SS, SCK, MOSI;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
    
    // Task: Reset DUT
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task: Wait for FWE assertion with timeout
    task wait_for_fwe(input integer timeout_cycles, output reg fwe_seen);
        begin
            integer count;
            fwe_seen = 0;
            count = 0;
            for (count = 0; count < timeout_cycles; count = count + 1) begin
                @(posedge Clk);
                if (FWE) begin
                    fwe_seen = 1;
                    count = timeout_cycles; // exit loop
                end
            end
        end
    endtask
    
    // Task: Perform SPI transaction and check FWE
    task spi_transaction(
        input [8:0] tx_data,
        input [7:0] expected_rx,
        input bit expect_fwe,
        input [255:0] test_name
    );
        begin
            reg fwe_seen;
            integer timeout_cycles;
            reg [7:0] rd_value;
            
            // Setup transaction
            TD = tx_data;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for transaction to complete (FWE should be asserted)
            timeout_cycles = 2000; // generous timeout for slow rates
            wait_for_fwe(timeout_cycles, fwe_seen);
            
            // Check FWE behavior
            if (expect_fwe) begin
                if (!fwe_seen) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - FWE not asserted when expected", test_name);
                end
                
                // Wait for RD to settle - sample after FWE deasserts or after additional cycles
                // The RD output may not be valid at the exact same cycle as FWE
                @(negedge Clk);
                @(negedge Clk);
                rd_value = RD;
                
                // Check RD value
                if (rd_value !== expected_rx) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - RD mismatch: expected %02h, got %02h", 
                           test_name, expected_rx, rd_value);
                end
            end else begin
                if (fwe_seen) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %0s - FWE asserted when not expected", test_name);
                end
            end
            
            // Wait for FWE to deassert
            @(negedge Clk);
            if (FWE) begin
                // Wait for deassertion with timeout
                wait(!FWE);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: fifo_write_ready - FWE asserted after full byte received
    task test_fifo_write_ready();
        begin
            // Test with different modes and data orders
            // Mode 0, MSB first
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hA5; // Expected received data
            spi_transaction(9'h1A5, 8'hA5, 1, "fifo_write_ready_mode0_msb");
            
            // Mode 1, LSB first
            reset_dut();
            LSB = 1;
            Mode = 2'b01;
            Rate = 3'b010;
            MISO = 8'h5A;
            spi_transaction(9'h15A, 8'h5A, 1, "fifo_write_ready_mode1_lsb");
            
            // Mode 2, MSB first
            reset_dut();
            LSB = 0;
            Mode = 2'b10;
            Rate = 3'b011;
            MISO = 8'hFF;
            spi_transaction(9'h1FF, 8'hFF, 1, "fifo_write_ready_mode2_msb");
            
            // Mode 3, LSB first
            reset_dut();
            LSB = 1;
            Mode = 2'b11;
            Rate = 3'b100;
            MISO = 8'h00;
            spi_transaction(9'h100, 8'h00, 1, "fifo_write_ready_mode3_lsb");
            
            // Test with different rates
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b111; // Slowest rate
            MISO = 8'h3C;
            spi_transaction(9'h13C, 8'h3C, 1, "fifo_write_ready_slow_rate");
            
            // Test with all zeros and all ones
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'h00;
            spi_transaction(9'h100, 8'h00, 1, "fifo_write_ready_all_zeros");
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hFF;
            spi_transaction(9'h1FF, 8'hFF, 1, "fifo_write_ready_all_ones");
        end
    endtask
    
    // Test 2: fifo_write_not_ready - FWE not asserted when no transaction
    task test_fifo_write_not_ready();
        begin
            reg fwe_seen;
            
            // After reset, FWE should be low
            reset_dut();
            @(negedge Clk);
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE high after reset");
            end
            
            // No DAV, FWE should remain low
            DAV = 0;
            #(CLK_PERIOD * 20);
            @(negedge Clk);
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE high without transaction");
            end
            
            // DAV asserted but not enough time for full byte
            reset_dut();
            TD = 9'h1A5;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            // Check after a few clocks that FWE is not yet asserted
            #(CLK_PERIOD * 5);
            @(negedge Clk);
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE asserted before byte complete");
            end
            
            // Wait for transaction to complete and FWE to assert
            wait_for_fwe(2000, fwe_seen);
            if (!fwe_seen) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE never asserted for valid transaction");
            end
            
            // After FWE asserted, it should deassert after one clock
            @(negedge Clk);
            @(negedge Clk);
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready - FWE not deasserted after read");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: FWE timing - should be asserted for exactly one clock
    task test_fwe_timing();
        begin
            reg fwe_seen;
            integer fwe_duration;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            MISO = 8'hA5;
            TD = 9'h1A5;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Wait for FWE
            wait_for_fwe(2000, fwe_seen);
            if (!fwe_seen) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE not asserted");
            end
            
            // Count FWE duration
            fwe_duration = 0;
            while (FWE) begin
                @(posedge Clk);
                fwe_duration = fwe_duration + 1;
                if (fwe_duration > 2) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE asserted for %0d clocks", fwe_duration);
                end
            end
            
            if (fwe_duration != 1) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] fwe_timing - FWE duration %0d, expected 1", fwe_duration);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: FWE with continuous transactions
    task test_continuous_transactions();
        begin
            reg fwe_seen;
            integer i;
            reg [7:0] rd_value;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Perform multiple transactions back-to-back
            for (i = 0; i < 5; i = i + 1) begin
                MISO = 8'hA0 | i;
                TD = {1'b1, 8'hA0 | i};
                DAV = 1;
                @(negedge Clk);
                DAV = 0;
                
                wait_for_fwe(2000, fwe_seen);
                if (!fwe_seen) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] continuous_transactions - FWE not asserted for transaction %0d", i);
                end
                
                // Wait for RD to settle
                @(negedge Clk);
                @(negedge Clk);
                rd_value = RD;
                
                // Check RD value
                if (rd_value !== (8'hA0 | i)) begin
                    $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] continuous_transactions - RD mismatch for transaction %0d", i);
                end
                
                // Wait for FWE deassertion
                @(negedge Clk);
                if (FWE) begin
                    wait(!FWE);
                end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: FWE not asserted during partial transmission
    task test_partial_transmission();
        begin
            reg fwe_seen;
            
            reset_dut();
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b111; // Slow rate to allow mid-transaction check
            MISO = 8'h55;
            TD = 9'h155;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
            // Check FWE is not asserted during transmission
            #(CLK_PERIOD * 10);
            @(negedge Clk);
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] partial_transmission - FWE asserted during transmission");
            end
            
            // Wait for completion
            wait_for_fwe(2000, fwe_seen);
            if (!fwe_seen) begin
                $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] partial_transmission - FWE never asserted");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test flow
    initial begin
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_fifo_write_ready();
        test_fifo_write_not_ready();
        test_fwe_timing();
        test_continuous_transactions();
        test_partial_transmission();
        
        // All tests passed
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Testbench timeout");
    end
    
endmodule

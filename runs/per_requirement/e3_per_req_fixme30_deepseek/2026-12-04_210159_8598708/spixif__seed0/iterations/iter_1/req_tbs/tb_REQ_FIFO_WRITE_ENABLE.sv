`timescale 1ns/1ps

module tb_REQ_FIFO_WRITE_ENABLE;
    // DUT interface signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Testbench control
    logic [7:0] expected_RD;
    logic expected_FWE;
    int error_count = 0;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk; // 10ns period
    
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
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(int n);
        repeat(n) @(negedge Clk);
    endtask
    
    // Task to wait for transfer completion (SS goes high)
    task wait_for_transfer_complete();
        // Wait for SS to go low (transfer start)
        wait(SS === 1'b0);
        // Wait for SS to go high (transfer complete)
        wait(SS === 1'b1);
        // Wait one more clock for FWE to settle
        @(negedge Clk);
    endtask
    
    // Task to drive MISO data based on SPI mode
    task drive_miso_data(
        input [7:0] rx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode
    );
        int bit_idx;
        logic [7:0] data_to_send;
        
        // Prepare data based on bit order
        if (lsb_first) begin
            data_to_send = rx_data;
        end else begin
            data_to_send = rx_data;
        end
        
        // Wait for SS to go low
        wait(SS === 1'b0);
        
        // Drive MISO bits synchronized with SCK edges
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Determine which bit to send
            if (lsb_first) begin
                MISO = data_to_send[bit_idx];
            end else begin
                MISO = data_to_send[7 - bit_idx];
            end
            
            // Wait for appropriate SCK edge based on mode
            case (spi_mode)
                2'b00: begin
                    // CPOL=0, CPHA=0: sample on rising edge
                    @(posedge SCK);
                    @(negedge SCK);
                end
                2'b01: begin
                    // CPOL=0, CPHA=1: sample on falling edge
                    @(negedge SCK);
                    @(posedge SCK);
                end
                2'b10: begin
                    // CPOL=1, CPHA=0: sample on falling edge
                    @(negedge SCK);
                    @(posedge SCK);
                end
                2'b11: begin
                    // CPOL=1, CPHA=1: sample on rising edge
                    @(posedge SCK);
                    @(negedge SCK);
                end
            endcase
        end
        
        // Hold MISO stable after transfer
        MISO = 0;
    endtask
    
    // Task to check FWE after a full byte transfer
    task check_fwe_after_transfer(
        input [7:0] tx_data,
        input [7:0] rx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [2:0] spi_rate,
        input string scenario
    );
        // Configure
        LSB = lsb_first;
        Mode = spi_mode;
        Rate = spi_rate;
        TD = {1'b0, tx_data};
        
        // Start transfer
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Drive MISO data in parallel with transfer
        fork
            drive_miso_data(rx_data, lsb_first, spi_mode);
            wait_for_transfer_complete();
        join
        
        // Check FWE should be high after full byte received
        if (FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not asserted after full byte transfer", scenario);
        end
        
        // Check RD matches expected
        if (RD !== rx_data) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: RD mismatch, expected %02h got %02h", scenario, rx_data, RD);
        end
        
        // Check FRE should be high too
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FRE not asserted after full byte transfer", scenario);
        end
        
        // Wait for FWE to deassert (should happen after next clock)
        wait_cycles(2);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not deasserted after read", scenario);
        end
    endtask
    
    // Task to check FWE is not asserted prematurely
    task check_fwe_not_ready(
        input [7:0] tx_data,
        input logic lsb_first,
        input logic [1:0] spi_mode,
        input logic [2:0] spi_rate,
        input string scenario
    );
        // Configure
        LSB = lsb_first;
        Mode = spi_mode;
        Rate = spi_rate;
        TD = {1'b0, tx_data};
        MISO = 0;
        
        // Start transfer
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Wait for SS to go low (transfer start)
        wait(SS === 1'b0);
        
        // Check FWE should be low during transfer (before completion)
        wait_cycles(4); // Wait a few cycles but not full transfer
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE asserted before full byte received", scenario);
        end
        
        // Complete the transfer by waiting for SS to go high
        wait(SS === 1'b1);
        @(negedge Clk);
        
        if (FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] %s: FWE not asserted after full byte", scenario);
        end
        wait_cycles(2);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: fifo_write_ready - MSB first, Mode 0, fastest rate
        $display("Testing fifo_write_ready - MSB first, Mode 0");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b000, "MSB_Mode0");
        
        // Test 2: fifo_write_ready - LSB first, Mode 0
        $display("Testing fifo_write_ready - LSB first, Mode 0");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b00, 3'b000, "LSB_Mode0");
        
        // Test 3: fifo_write_ready - MSB first, Mode 1
        $display("Testing fifo_write_ready - MSB first, Mode 1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b01, 3'b000, "MSB_Mode1");
        
        // Test 4: fifo_write_ready - LSB first, Mode 1
        $display("Testing fifo_write_ready - LSB first, Mode 1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b01, 3'b000, "LSB_Mode1");
        
        // Test 5: fifo_write_ready - MSB first, Mode 2
        $display("Testing fifo_write_ready - MSB first, Mode 2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b10, 3'b000, "MSB_Mode2");
        
        // Test 6: fifo_write_ready - LSB first, Mode 2
        $display("Testing fifo_write_ready - LSB first, Mode 2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b10, 3'b000, "LSB_Mode2");
        
        // Test 7: fifo_write_ready - MSB first, Mode 3
        $display("Testing fifo_write_ready - MSB first, Mode 3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b11, 3'b000, "MSB_Mode3");
        
        // Test 8: fifo_write_ready - LSB first, Mode 3
        $display("Testing fifo_write_ready - LSB first, Mode 3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 1, 2'b11, 3'b000, "LSB_Mode3");
        
        // Test 9: fifo_write_ready - different data patterns
        $display("Testing fifo_write_ready - data patterns");
        check_fwe_after_transfer(8'h00, 8'hFF, 0, 2'b00, 3'b000, "Data_00_FF");
        check_fwe_after_transfer(8'hFF, 8'h00, 0, 2'b00, 3'b000, "Data_FF_00");
        check_fwe_after_transfer(8'h55, 8'hAA, 1, 2'b00, 3'b000, "Data_55_AA");
        
        // Test 10: fifo_write_ready - different rates
        $display("Testing fifo_write_ready - rates");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b001, "Rate1");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b010, "Rate2");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b011, "Rate3");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b100, "Rate4");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b101, "Rate5");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b110, "Rate6");
        check_fwe_after_transfer(8'hA5, 8'h5A, 0, 2'b00, 3'b111, "Rate7");
        
        // Test 11: fifo_write_not_ready - FWE should be low during transfer
        $display("Testing fifo_write_not_ready");
        check_fwe_not_ready(8'hA5, 0, 2'b00, 3'b000, "NotReady_MSB_Mode0");
        check_fwe_not_ready(8'hA5, 1, 2'b00, 3'b000, "NotReady_LSB_Mode0");
        check_fwe_not_ready(8'hA5, 0, 2'b01, 3'b000, "NotReady_MSB_Mode1");
        check_fwe_not_ready(8'hA5, 1, 2'b01, 3'b000, "NotReady_LSB_Mode1");
        
        // Test 12: FWE should not be asserted when no transfer
        $display("Testing FWE not asserted without transfer");
        DAV = 0;
        wait_cycles(5);
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without transfer");
        end
        
        // Test 13: FWE after reset
        $display("Testing FWE after reset");
        reset_dut();
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not low after reset");
        end
        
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

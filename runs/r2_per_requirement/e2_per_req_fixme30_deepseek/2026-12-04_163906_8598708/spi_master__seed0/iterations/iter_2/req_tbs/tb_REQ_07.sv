`timescale 1ns/1ps

module tb_REQ_07;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    integer test_count = 0;
    logic [7:0] tx_data_reg;
    logic [7:0] rx_data_reg;
    
    // Tri-state data bus control
    logic [7:0] data_drive;
    logic data_drive_en;
    
    assign data = data_drive_en ? data_drive : 8'hZZ;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_drive = 8'h00;
        data_drive_en = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to wait for busy state
    task wait_for_busy;
        // Wait for ss to go low indicating busy state
        wait(ss == 0);
    endtask
    
    // Task to wait for idle state
    task wait_for_idle;
        // Wait for ss to go high indicating idle
        wait(ss == 1);
    endtask
    
    // Task to start a transmission
    task start_transmission(input [7:0] tx_data, input bit_order, input [1:0] spi_mode);
        // Set configuration
        lsbfirst = bit_order;
        mode = spi_mode;
        prescaller = 3'b000; // Fastest clock for testing
        
        // Write data
        @(negedge clk);
        data_drive = tx_data;
        data_drive_en = 1;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive_en = 0;
    endtask
    
    // Task to check MISO shifting for MSB first
    task check_msb_shift(input [7:0] tx_data, input [7:0] rx_data);
        integer bit_idx;
        logic [7:0] expected_mosi;
        logic [7:0] expected_miso;
        
        expected_mosi = tx_data;
        expected_miso = rx_data;
        
        // Wait for busy state
        wait_for_busy();
        
        // Check each bit transmission
        for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
            // Wait for appropriate clock edge based on mode
            if (mode[1] == 0) begin
                // CPOL=0: sample on rising edge
                @(posedge sck);
            end else begin
                // CPOL=1: sample on falling edge
                @(negedge sck);
            end
            
            // Check MOSI output
            if (mosi !== expected_mosi[bit_idx]) begin
                $fatal(1, "FAIL: [REQ_07] MSB shift MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_idx, expected_mosi[bit_idx], mosi);
            end
            
            // Set MISO input
            miso = expected_miso[bit_idx];
            
            // Wait for next clock edge to complete shift
            if (mode[1] == 0) begin
                @(negedge sck);
            end else begin
                @(posedge sck);
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Check received data
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        if (data !== expected_miso) begin
            $fatal(1, "FAIL: [REQ_07] MSB shift received data mismatch: expected %h, got %h", 
                   expected_miso, data);
        end
    endtask
    
    // Task to check MISO shifting for LSB first
    task check_lsb_shift(input [7:0] tx_data, input [7:0] rx_data);
        integer bit_idx;
        logic [7:0] expected_mosi;
        logic [7:0] expected_miso;
        
        expected_mosi = tx_data;
        expected_miso = rx_data;
        
        // Wait for busy state
        wait_for_busy();
        
        // Check each bit transmission
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for appropriate clock edge based on mode
            if (mode[1] == 0) begin
                // CPOL=0: sample on rising edge
                @(posedge sck);
            end else begin
                // CPOL=1: sample on falling edge
                @(negedge sck);
            end
            
            // Check MOSI output
            if (mosi !== expected_mosi[bit_idx]) begin
                $fatal(1, "FAIL: [REQ_07] LSB shift MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_idx, expected_mosi[bit_idx], mosi);
            end
            
            // Set MISO input
            miso = expected_miso[bit_idx];
            
            // Wait for next clock edge to complete shift
            if (mode[1] == 0) begin
                @(negedge sck);
            end else begin
                @(posedge sck);
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Check received data
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        if (data !== expected_miso) begin
            $fatal(1, "FAIL: [REQ_07] LSB shift received data mismatch: expected %h, got %h", 
                   expected_miso, data);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_drive = 8'h00;
        data_drive_en = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: MSB first, MISO = 0
        $display("Test: msb_shift_miso_0");
        start_transmission(8'hA5, 0, 2'b00);
        check_msb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 2: MSB first, MISO = 1
        $display("Test: msb_shift_miso_1");
        reset_dut();
        start_transmission(8'h5A, 0, 2'b00);
        check_msb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test 3: LSB first, MISO = 0
        $display("Test: lsb_shift_miso_0");
        reset_dut();
        start_transmission(8'hA5, 1, 2'b00);
        check_lsb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 4: LSB first, MISO = 1
        $display("Test: lsb_shift_miso_1");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b00);
        check_lsb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test with different SPI modes to ensure phase handling
        // Test 5: MSB first, mode 1 (CPOL=0, CPHA=1)
        $display("Test: msb_shift_miso_0_mode1");
        reset_dut();
        start_transmission(8'hA5, 0, 2'b01);
        check_msb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 6: LSB first, mode 2 (CPOL=1, CPHA=0)
        $display("Test: lsb_shift_miso_1_mode2");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b10);
        check_lsb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test 7: MSB first, mode 3 (CPOL=1, CPHA=1)
        $display("Test: msb_shift_miso_1_mode3");
        reset_dut();
        start_transmission(8'hA5, 0, 2'b11);
        check_msb_shift(8'hA5, 8'hFF);
        test_count++;
        
        // Test 8: LSB first, mode 3 (CPOL=1, CPHA=1)
        $display("Test: lsb_shift_miso_0_mode3");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b11);
        check_lsb_shift(8'h5A, 8'h00);
        test_count++;
        
        $display("PASS: [REQ_07]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_07] Testbench timeout");
    end

endmodule

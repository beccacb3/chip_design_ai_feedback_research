`timescale 1ns/1ps

module tb_REQ_08;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control
    logic [7:0] data_in;
    logic [7:0] data_out;
    logic data_drive;
    
    // Bidirectional data handling
    assign data = data_drive ? data_in : 8'hZ;
    assign data_out = data;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
    ) dut (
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            miso = 0;
            data_drive = 0;
            data_in = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data_drive = 1;
            data_in = write_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_drive = 0;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        begin
            // Wait for busy state to complete (ss goes high)
            wait(ss == 1);
            @(negedge clk);
        end
    endtask
    
    // Task to check MOSI bit at specific clock phase
    task check_mosi_bit(input int bit_index, input logic expected_bit, input string scenario);
        begin
            int bit_count;
            bit_count = 0;
            
            // Wait for ss to go low (start of transmission)
            wait(ss == 0);
            
            // Skip initial setup cycles
            repeat(2) @(posedge clk);
            
            // Wait for the target bit
            while (bit_count < bit_index) begin
                @(posedge clk);
                // Count complete bit periods (8 clock cycles per bit with prescaler=1)
                if (sck == 1) begin
                    bit_count++;
                end
            end
            
            // Check MOSI on the opposite phase (when sck is low for mode 0)
            @(negedge sck);
            #1;
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] %s - MOSI bit %0d expected %b, got %b", scenario, bit_index, expected_bit, mosi);
            end
        end
    endtask
    
    // Test 1: MSB first MOSI phase check
    task test_msb_mosi_phase();
        begin
            logic [7:0] test_data;
            test_data = 8'b10110010;
            
            $display("Starting MSB MOSI phase test");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write data
            write_data(test_data);
            
            // Wait for transmission to start
            wait(ss == 0);
            
            // Check first bit (MSB = bit 7)
            // Wait for first bit period
            repeat(2) @(posedge clk);
            @(negedge sck);
            #1;
            if (mosi !== test_data[7]) begin
                $fatal(1, "FAIL: [REQ_08] msb_mosi_phase - First bit expected %b, got %b", test_data[7], mosi);
            end
            
            // Check second bit
            repeat(8) @(posedge clk);
            @(negedge sck);
            #1;
            if (mosi !== test_data[6]) begin
                $fatal(1, "FAIL: [REQ_08] msb_mosi_phase - Second bit expected %b, got %b", test_data[6], mosi);
            end
            
            // Wait for completion
            wait_for_completion();
        end
    endtask
    
    // Test 2: LSB first MOSI phase check
    task test_lsb_mosi_phase();
        begin
            logic [7:0] test_data;
            test_data = 8'b01001101;
            
            $display("Starting LSB MOSI phase test");
            reset_dut();
            
            // Configure for LSB first, mode 0
            lsbfirst = 1;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write data
            write_data(test_data);
            
            // Wait for transmission to start
            wait(ss == 0);
            
            // Check first bit (LSB = bit 0)
            repeat(2) @(posedge clk);
            @(negedge sck);
            #1;
            if (mosi !== test_data[0]) begin
                $fatal(1, "FAIL: [REQ_08] lsb_mosi_phase - First bit expected %b, got %b", test_data[0], mosi);
            end
            
            // Check second bit
            repeat(8) @(posedge clk);
            @(negedge sck);
            #1;
            if (mosi !== test_data[1]) begin
                $fatal(1, "FAIL: [REQ_08] lsb_mosi_phase - Second bit expected %b, got %b", test_data[1], mosi);
            end
            
            // Wait for completion
            wait_for_completion();
        end
    endtask
    
    // Test 3: Word complete - data captured and ss deasserted
    task test_word_complete();
        begin
            logic [7:0] test_data;
            logic [7:0] received_data;
            test_data = 8'hA5;
            
            $display("Starting word complete test");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write data
            write_data(test_data);
            
            // Wait for transmission to complete
            wait_for_completion();
            
            // Check ss is deasserted
            if (ss !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete - SS should be high after completion");
            end
            
            // Check charreceived is asserted
            if (charreceived !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete - charreceived should be asserted");
            end
            
            // Read received data
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
            received_data = data_out;
            
            // Check received data (miso was 0, so received data should be 0)
            if (received_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_08] word_complete - Received data expected 0x00, got 0x%02h", received_data);
            end
        end
    endtask
    
    // Test 4: Word complete with no more data - returns to idle
    task test_word_complete_no_more_data();
        begin
            logic [7:0] test_data;
            test_data = 8'h3C;
            
            $display("Starting word complete no more data test");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write data
            write_data(test_data);
            
            // Wait for transmission to complete
            wait_for_completion();
            
            // Check buffempty is high (no more data)
            if (buffempty !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data - buffempty should be high");
            end
            
            // Check ss is high
            if (ss !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data - SS should be high");
            end
            
            // Verify module is idle by checking no further transmission occurs
            #100;
            if (ss !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete_no_more_data - Module should remain idle");
            end
        end
    endtask
    
    // Test 5: Word complete with queued data - immediate next transmission
    task test_word_complete_queued_data();
        begin
            logic [7:0] test_data1, test_data2;
            test_data1 = 8'h55;
            test_data2 = 8'hAA;
            
            $display("Starting word complete queued data test");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write first data
            write_data(test_data1);
            
            // Wait for transmission to start
            wait(ss == 0);
            
            // Write second data while first is transmitting
            #20;
            write_data(test_data2);
            
            // Wait for first transmission to complete
            wait_for_completion();
            
            // Check that a new transmission starts (ss goes low again)
            wait(ss == 0);
            
            // Verify second transmission is happening
            #10;
            if (ss !== 0) begin
                $fatal(1, "FAIL: [REQ_08] word_complete_queued_data - Second transmission should start");
            end
            
            // Wait for second transmission to complete
            wait_for_completion();
            
            // Check final state
            if (ss !== 1) begin
                $fatal(1, "FAIL: [REQ_08] word_complete_queued_data - SS should be high after all data sent");
            end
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
        data_drive = 0;
        data_in = 8'h00;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Run tests
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();
        
        // All tests passed
        $display("PASS: [REQ_08]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_08] Testbench timeout");
    end

endmodule

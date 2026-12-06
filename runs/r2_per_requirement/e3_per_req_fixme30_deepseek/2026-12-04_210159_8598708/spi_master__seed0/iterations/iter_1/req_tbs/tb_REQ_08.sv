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
            repeat (4) @(posedge clk);
            rst = 0;
            @(posedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        begin
            @(negedge clk);
            data_drive = 1;
            data_in = value;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_drive = 0;
        end
    endtask
    
    // Task to read data from DUT
    task read_data(output [7:0] value);
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
            value = data;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        begin
            // Wait for busy state to complete
            wait (ss == 1'b1);
            // Wait for charreceived pulse
            @(posedge charreceived);
            @(negedge clk);
        end
    endtask
    
    // Task to check MOSI bit - sample on rising edge (data stable)
    task check_mosi_bit(input logic expected_bit, input string phase_desc);
        begin
            @(posedge sck);
            #1; // Small delay to avoid race
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] MOSI mismatch at %s: expected %b, got %b", phase_desc, expected_bit, mosi);
            end
        end
    endtask
    
    // Task to check first MOSI bit (driven when SS asserts)
    task check_first_mosi_bit(input logic expected_bit, input string phase_desc);
        begin
            // Wait for SS to go low
            wait (ss == 1'b0);
            #1; // Small delay for data to settle
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] MOSI mismatch at %s: expected %b, got %b", phase_desc, expected_bit, mosi);
            end
        end
    endtask
    
    // Test scenario 1: MSB first MOSI phase
    task test_msb_mosi_phase();
        logic [7:0] test_data;
        logic [7:0] received_data;
        integer i;
        begin
            $display("Testing MSB first MOSI phase...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            test_data = 8'b10110010;
            write_data(test_data);
            
            // Check first bit (driven when SS asserts)
            check_first_mosi_bit(test_data[7], "MSB first bit 7");
            
            // Check remaining bits on rising edges
            for (i = 6; i >= 0; i--) begin
                check_mosi_bit(test_data[i], $sformatf("MSB first bit %0d", i));
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_08] MSB first received data mismatch: expected 00, got %h", received_data);
            end
        end
    endtask
    
    // Test scenario 2: LSB first MOSI phase
    task test_lsb_mosi_phase();
        logic [7:0] test_data;
        logic [7:0] received_data;
        integer i;
        begin
            $display("Testing LSB first MOSI phase...");
            reset_dut();
            
            // Configure for LSB first, mode 0
            lsbfirst = 1;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            test_data = 8'b11001011;
            write_data(test_data);
            
            // Check first bit (driven when SS asserts)
            check_first_mosi_bit(test_data[0], "LSB first bit 0");
            
            // Check remaining bits on rising edges
            for (i = 1; i < 8; i++) begin
                check_mosi_bit(test_data[i], $sformatf("LSB first bit %0d", i));
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_08] LSB first received data mismatch: expected 00, got %h", received_data);
            end
        end
    endtask
    
    // Test scenario 3: Word complete with data capture
    task test_word_complete();
        logic [7:0] received_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("Testing word complete with data capture...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            write_data(8'hA5);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Provide MISO data during transmission
            expected_data = 8'h5A;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data[i];
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_08] Word complete data capture mismatch: expected %h, got %h", expected_data, received_data);
            end
        end
    endtask
    
    // Test scenario 4: Word complete with no more data
    task test_word_complete_no_more_data();
        logic [7:0] received_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("Testing word complete with no more data...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            write_data(8'h3C);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Provide MISO data
            expected_data = 8'hC3;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data[i];
            end
            
            // Wait for completion
            wait_for_completion();
            
            // Verify SS is deasserted (high)
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_08] SS not deasserted after word complete with no more data");
            end
            
            // Verify buffempty is high (no more data)
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_08] buffempty not high after word complete with no more data");
            end
            
            // Verify received data
            read_data(received_data);
            if (received_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_08] No more data received mismatch: expected %h, got %h", expected_data, received_data);
            end
        end
    endtask
    
    // Test scenario 5: Word complete with queued data
    task test_word_complete_queued_data();
        logic [7:0] received_data1, received_data2;
        logic [7:0] expected_data1, expected_data2;
        integer i;
        begin
            $display("Testing word complete with queued data...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write first data
            write_data(8'h12);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Queue second data during first transmission
            write_data(8'h34);
            
            // Provide MISO data for first word
            expected_data1 = 8'hAB;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data1[i];
            end
            
            // Wait for first word completion
            wait_for_completion();
            
            // Verify SS remains low (more data queued)
            if (ss !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_08] SS deasserted prematurely with queued data");
            end
            
            // Verify first received data
            read_data(received_data1);
            if (received_data1 !== expected_data1) begin
                $fatal(1, "FAIL: [REQ_08] First queued data received mismatch: expected %h, got %h", expected_data1, received_data1);
            end
            
            // Provide MISO data for second word
            expected_data2 = 8'hCD;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data2[i];
            end
            
            // Wait for second word completion
            wait_for_completion();
            
            // Verify SS is deasserted after second word
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_08] SS not deasserted after final queued data");
            end
            
            // Verify second received data
            read_data(received_data2);
            if (received_data2 !== expected_data2) begin
                $fatal(1, "FAIL: [REQ_08] Second queued data received mismatch: expected %h, got %h", expected_data2, received_data2);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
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
        
        // Run all test scenarios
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

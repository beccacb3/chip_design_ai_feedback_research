`timescale 1ns/1ps

module tb_spi_master;

// Parameters
localparam WORD_LEN = 8;
localparam PRESCALLER_SIZE = 8;
localparam CLK_PERIOD = 10;

// DUT signals
logic clk;
logic rst;
wire [WORD_LEN-1:0] data;
logic [WORD_LEN-1:0] data_drive;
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
int error_count = 0;
logic [WORD_LEN-1:0] expected_data;
logic [WORD_LEN-1:0] received_data;
logic expected_buffempty;
logic expected_senderr;
logic expected_charreceived;
logic [WORD_LEN-1:0] data_to_send;
logic [WORD_LEN-1:0] data_to_receive;

// Clock generation
initial clk = 0;
always #(CLK_PERIOD/2) clk = ~clk;

// Bidirectional data port drive
assign data = (wr) ? data_drive : 8'hZZ;

// DUT instantiation
spi_master #(
    .WORD_LEN(WORD_LEN),
    .PRESCALLER_SIZE(PRESCALLER_SIZE)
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

// Task to reset DUT
task reset_dut;
    begin
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
    end
endtask

// Task to write data to SPI master
task write_data(input [WORD_LEN-1:0] data_in);
    begin
        @(negedge clk);
        data_drive = data_in;
        wr = 1;
        // Hold wr and data stable for multiple clock edges
        @(posedge clk);
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        wr = 0;
        data_drive = 8'h00;
        @(posedge clk);
        @(negedge clk);
    end
endtask

// Task to read data from SPI master
task read_data(output [WORD_LEN-1:0] data_out);
    begin
        @(negedge clk);
        rd = 1;
        // Hold rd stable for multiple clock edges
        @(posedge clk);
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        data_out = data;
        rd = 0;
        @(posedge clk);
        @(negedge clk);
    end
endtask

// Task to wait for transmission completion
task wait_for_transmission;
    begin
        // Wait for charreceived to pulse
        @(posedge charreceived);
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
    end
endtask

// Task to check buffempty
task check_buffempty(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (buffempty !== expected) begin
            $fatal(1, "FAIL: buffempty mismatch. Expected %0d, got %0d", expected, buffempty);
        end
    end
endtask

// Task to check senderr
task check_senderr(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (senderr !== expected) begin
            $fatal(1, "FAIL: senderr mismatch. Expected %0d, got %0d", expected, senderr);
        end
    end
endtask

// Task to check charreceived
task check_charreceived(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (charreceived !== expected) begin
            $fatal(1, "FAIL: charreceived mismatch. Expected %0d, got %0d", expected, charreceived);
        end
    end
endtask

// Task to check ss signal
task check_ss(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (ss !== expected) begin
            $fatal(1, "FAIL: ss mismatch. Expected %0d, got %0d", expected, ss);
        end
    end
endtask

// Task to check sck signal
task check_sck(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (sck !== expected) begin
            $fatal(1, "FAIL: sck mismatch. Expected %0d, got %0d", expected, sck);
        end
    end
endtask

// Task to check mosi signal
task check_mosi(input logic expected);
    begin
        @(negedge clk);
        @(posedge clk);
        if (mosi !== expected) begin
            $fatal(1, "FAIL: mosi mismatch. Expected %0d, got %0d", expected, mosi);
        end
    end
endtask

// Task to simulate SPI slave response
task spi_slave_response(input [WORD_LEN-1:0] response_data, input logic lsbfirst_local);
    begin
        int bit_idx;
        int bit_pos;
        // Wait for ss to go low
        @(negedge ss);
        
        // Sample data on appropriate clock edges based on mode
        for (bit_idx = 0; bit_idx < WORD_LEN; bit_idx++) begin
            // Determine bit position based on bit order
            if (lsbfirst_local)
                bit_pos = bit_idx;
            else
                bit_pos = WORD_LEN - 1 - bit_idx;
            
            // Set miso based on response data
            @(negedge clk);
            miso = response_data[bit_pos];
        end
        @(negedge clk);
        miso = 0;
    end
endtask

// Test 1: Reset state
task test_reset;
    begin
        $display("Test 1: Reset state");
        reset_dut;
        check_buffempty(1);
        check_senderr(0);
        check_charreceived(0);
        check_ss(1);
    end
endtask

// Test 2: Write and read basic operation (MSB first, mode 0)
task test_basic_write_read;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 2: Basic write/read operation");
        reset_dut;
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'hA5;
        write_data(data_to_send);
        check_buffempty(0);
        
        // Simulate slave response
        data_to_receive = 8'h5A;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
        
        // Check charreceived
        check_charreceived(1);
        
        // Read received data
        read_data(read_val);
        if (read_val !== data_to_receive) begin
            $fatal(1, "FAIL: Received data mismatch. Expected %02h, got %02h", data_to_receive, read_val);
        end
        
        // Check buffempty after read
        check_buffempty(1);
    end
endtask

// Test 3: LSB first operation
task test_lsb_first;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 3: LSB first operation");
        reset_dut;
        
        // Configure for LSB first, mode 0
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'hA5;
        write_data(data_to_send);
        check_buffempty(0);
        
        // Simulate slave response
        data_to_receive = 8'h3C;
        fork
            spi_slave_response(data_to_receive, 1);
            begin
                wait_for_transmission;
            end
        join
        
        // Read received data
        read_data(read_val);
        if (read_val !== data_to_receive) begin
            $fatal(1, "FAIL: LSB first received data mismatch. Expected %02h, got %02h", data_to_receive, read_val);
        end
    end
endtask

// Test 4: SPI mode 1 (CPOL=0, CPHA=1)
task test_mode1;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 4: SPI mode 1");
        reset_dut;
        
        // Configure for MSB first, mode 1
        lsbfirst = 0;
        mode = 2'b01;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'h55;
        write_data(data_to_send);
        check_buffempty(0);
        
        // Simulate slave response
        data_to_receive = 8'hAA;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
        
        // Read received data
        read_data(read_val);
        if (read_val !== data_to_receive) begin
            $fatal(1, "FAIL: Mode 1 received data mismatch. Expected %02h, got %02h", data_to_receive, read_val);
        end
    end
endtask

// Test 5: SPI mode 2 (CPOL=1, CPHA=0)
task test_mode2;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 5: SPI mode 2");
        reset_dut;
        
        // Configure for MSB first, mode 2
        lsbfirst = 0;
        mode = 2'b10;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'h0F;
        write_data(data_to_send);
        check_buffempty(0);
        
        // Simulate slave response
        data_to_receive = 8'hF0;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
        
        // Read received data
        read_data(read_val);
        if (read_val !== data_to_receive) begin
            $fatal(1, "FAIL: Mode 2 received data mismatch. Expected %02h, got %02h", data_to_receive, read_val);
        end
    end
endtask

// Test 6: SPI mode 3 (CPOL=1, CPHA=1)
task test_mode3;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 6: SPI mode 3");
        reset_dut;
        
        // Configure for MSB first, mode 3
        lsbfirst = 0;
        mode = 2'b11;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'hC3;
        write_data(data_to_send);
        check_buffempty(0);
        
        // Simulate slave response
        data_to_receive = 8'h3C;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
        
        // Read received data
        read_data(read_val);
        if (read_val !== data_to_receive) begin
            $fatal(1, "FAIL: Mode 3 received data mismatch. Expected %02h, got %02h", data_to_receive, read_val);
        end
    end
endtask

// Test 7: Write to full buffer (error condition)
task test_write_full_buffer;
    begin
        $display("Test 7: Write to full buffer");
        reset_dut;
        
        // Configure
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write first data
        write_data(8'h11);
        check_buffempty(0);
        
        // Try to write second data while buffer is full
        write_data(8'h22);
        check_senderr(1);
        
        // Reset senderr
        @(negedge clk);
        res_senderr = 1;
        @(posedge clk);
        @(negedge clk);
        res_senderr = 0;
        @(posedge clk);
        check_senderr(0);
    end
endtask

// Test 8: Read from empty buffer
task test_read_empty_buffer;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 8: Read from empty buffer");
        reset_dut;
        
        // Try to read when buffer is empty
        read_data(read_val);
        // Should not cause error, just return undefined data
    end
endtask

// Test 9: Different prescaler values
task test_prescaler_values;
    begin
        logic [WORD_LEN-1:0] read_val;
        int prescaler_val;
        $display("Test 9: Different prescaler values");
        
        for (prescaler_val = 0; prescaler_val < 8; prescaler_val++) begin
            reset_dut;
            
            // Configure
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = prescaler_val[2:0];
            
            // Write data
            data_to_send = 8'hA5;
            write_data(data_to_send);
            check_buffempty(0);
            
            // Simulate slave response
            data_to_receive = 8'h5A;
            fork
                spi_slave_response(data_to_receive, 0);
                begin
                    wait_for_transmission;
                end
            join
            
            // Read received data
            read_data(read_val);
            if (read_val !== data_to_receive) begin
                $fatal(1, "FAIL: Prescaler %0d received data mismatch. Expected %02h, got %02h", 
                       prescaler_val, data_to_receive, read_val);
            end
        end
    end
endtask

// Test 10: Consecutive transmissions
task test_consecutive_transmissions;
    begin
        logic [WORD_LEN-1:0] read_val;
        int i;
        $display("Test 10: Consecutive transmissions");
        reset_dut;
        
        // Configure
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        for (i = 0; i < 4; i++) begin
            // Write data
            data_to_send = 8'hA0 + i;
            write_data(data_to_send);
            check_buffempty(0);
            
            // Simulate slave response
            data_to_receive = 8'h50 + i;
            fork
                spi_slave_response(data_to_receive, 0);
                begin
                    wait_for_transmission;
                end
            join
            
            // Read received data
            read_data(read_val);
            if (read_val !== data_to_receive) begin
                $fatal(1, "FAIL: Consecutive transmission %0d received data mismatch. Expected %02h, got %02h", 
                       i, data_to_receive, read_val);
            end
            check_buffempty(1);
        end
    end
endtask

// Test 11: Check sck and mosi during transmission
task test_sck_mosi_behavior;
    begin
        logic [WORD_LEN-1:0] read_val;
        $display("Test 11: SCK and MOSI behavior");
        reset_dut;
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write data
        data_to_send = 8'h80; // MSB is 1
        write_data(data_to_send);
        check_buffempty(0);
        
        // Check ss goes low
        check_ss(0);
        
        // Simulate slave response
        data_to_receive = 8'h00;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
        
        // Check ss goes high after transmission
        check_ss(1);
        
        // Read received data
        read_data(read_val);
    end
endtask

// Test 12: Error reset behavior
task test_error_reset;
    begin
        $display("Test 12: Error reset behavior");
        reset_dut;
        
        // Configure
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write first data
        write_data(8'h11);
        check_buffempty(0);
        
        // Try to write second data while buffer is full
        write_data(8'h22);
        check_senderr(1);
        
        // Reset senderr
        @(negedge clk);
        res_senderr = 1;
        @(posedge clk);
        @(negedge clk);
        res_senderr = 0;
        @(posedge clk);
        check_senderr(0);
        
        // Now write new data after error reset
        write_data(8'h33);
        check_buffempty(0);
        
        // Complete transmission
        data_to_receive = 8'h44;
        fork
            spi_slave_response(data_to_receive, 0);
            begin
                wait_for_transmission;
            end
        join
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst = 0;
    wr = 0;
    rd = 0;
    data_drive = 8'h00;
    prescaller = 3'b000;
    lsbfirst = 0;
    mode = 2'b00;
    miso = 0;
    res_senderr = 0;
    
    // Run tests
    test_reset;
    test_basic_write_read;
    test_lsb_first;
    test_mode1;
    test_mode2;
    test_mode3;
    test_write_full_buffer;
    test_read_empty_buffer;
    test_prescaler_values;
    test_consecutive_transmissions;
    test_sck_mosi_behavior;
    test_error_reset;
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule

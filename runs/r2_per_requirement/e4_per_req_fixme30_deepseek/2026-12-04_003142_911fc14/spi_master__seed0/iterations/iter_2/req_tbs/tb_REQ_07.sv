`timescale 1ns/1ps

module tb_REQ_07;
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
    
    // Testbench signals
    logic [7:0] data_in;
    logic [7:0] data_out;
    logic [7:0] expected_rx;
    logic [7:0] expected_tx;
    logic [7:0] shift_reg_out;
    logic [7:0] shift_reg_in;
    integer bit_count;
    integer error_count;
    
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
    
    // Data bus connection
    assign data = wr ? data_in : 8'hZ;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_in = 8'h00;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to wait for busy state
    task wait_for_busy();
        begin
            // Wait for ss to go low indicating busy state
            wait(ss == 0);
            @(negedge clk);
        end
    endtask
    
    // Task to wait for transmission complete
    task wait_for_complete();
        begin
            // Wait for ss to go high indicating idle
            wait(ss == 1);
            @(negedge clk);
        end
    endtask
    
    // Task to perform write operation
    task write_data(input [7:0] data_val);
        begin
            @(negedge clk);
            data_in = data_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_in = 8'h00;
        end
    endtask
    
    // Task to read received data
    task read_data(output [7:0] data_val);
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            data_val = data;
            rd = 0;
        end
    endtask
    
    // Task to verify MISO shifting for MSB first
    task check_msb_shift(input [7:0] tx_data, input [7:0] rx_data);
        begin
            integer i;
            logic [7:0] expected_mosi;
            logic [7:0] expected_miso;
            
            expected_mosi = tx_data;
            expected_miso = rx_data;
            
            // Wait for busy state
            wait_for_busy();
            
            // Monitor each bit transmission
            for (i = 0; i < 8; i++) begin
                // For CPOL=0: check MOSI on falling edge, drive MISO before rising edge
                if (mode[1] == 0) begin
                    // Wait for falling edge (MOSI should be stable here)
                    @(negedge sck);
                    #1;  // Small settling delay
                    // Check MOSI output
                    if (mosi !== expected_mosi[7-i]) begin
                        $fatal(1, "FAIL: [REQ_07] MSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[7-i], mosi);
                    end
                    // Drive MISO for the upcoming rising edge
                    miso = expected_miso[7-i];
                    #1;
                    @(posedge sck);
                end else begin
                    // CPOL=1: check MOSI on rising edge, drive MISO before falling edge
                    @(posedge sck);
                    #1;  // Small settling delay
                    // Check MOSI output
                    if (mosi !== expected_mosi[7-i]) begin
                        $fatal(1, "FAIL: [REQ_07] MSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[7-i], mosi);
                    end
                    // Drive MISO for the upcoming falling edge
                    miso = expected_miso[7-i];
                    #1;
                    @(negedge sck);
                end
            end
            
            // Wait for completion
            wait_for_complete();
            
            // Read received data
            read_data(data_out);
            
            // Verify received data
            if (data_out !== rx_data) begin
                $fatal(1, "FAIL: [REQ_07] MSB first received data mismatch: expected %h, got %h", 
                       rx_data, data_out);
            end
        end
    endtask
    
    // Task to verify MISO shifting for LSB first
    task check_lsb_shift(input [7:0] tx_data, input [7:0] rx_data);
        begin
            integer i;
            logic [7:0] expected_mosi;
            logic [7:0] expected_miso;
            
            expected_mosi = tx_data;
            expected_miso = rx_data;
            
            // Wait for busy state
            wait_for_busy();
            
            // Monitor each bit transmission
            for (i = 0; i < 8; i++) begin
                // For CPOL=0: check MOSI on falling edge, drive MISO before rising edge
                if (mode[1] == 0) begin
                    // Wait for falling edge (MOSI should be stable here)
                    @(negedge sck);
                    #1;  // Small settling delay
                    // Check MOSI output
                    if (mosi !== expected_mosi[i]) begin
                        $fatal(1, "FAIL: [REQ_07] LSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[i], mosi);
                    end
                    // Drive MISO for the upcoming rising edge
                    miso = expected_miso[i];
                    #1;
                    @(posedge sck);
                end else begin
                    // CPOL=1: check MOSI on rising edge, drive MISO before falling edge
                    @(posedge sck);
                    #1;  // Small settling delay
                    // Check MOSI output
                    if (mosi !== expected_mosi[i]) begin
                        $fatal(1, "FAIL: [REQ_07] LSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[i], mosi);
                    end
                    // Drive MISO for the upcoming falling edge
                    miso = expected_miso[i];
                    #1;
                    @(negedge sck);
                end
            end
            
            // Wait for completion
            wait_for_complete();
            
            // Read received data
            read_data(data_out);
            
            // Verify received data
            if (data_out !== rx_data) begin
                $fatal(1, "FAIL: [REQ_07] LSB first received data mismatch: expected %h, got %h", 
                       rx_data, data_out);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        error_count = 0;
        
        // Test 1: MSB first, MISO = 0
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;  // CPOL=0, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'hA5;
        expected_rx = 8'h00;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift MISO=0 test completed");
        
        // Test 2: MSB first, MISO = 1
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'h5A;
        expected_rx = 8'hFF;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift MISO=1 test completed");
        
        // Test 3: LSB first, MISO = 0
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'hA5;
        expected_rx = 8'h00;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift MISO=0 test completed");
        
        // Test 4: LSB first, MISO = 1
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'h5A;
        expected_rx = 8'hFF;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift MISO=1 test completed");
        
        // Test 5: MSB first with different SPI mode (CPOL=1)
        reset_dut();
        lsbfirst = 0;
        mode = 2'b10;  // CPOL=1, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'h3C;
        expected_rx = 8'hC3;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with CPOL=1 test completed");
        
        // Test 6: LSB first with different SPI mode (CPOL=1)
        reset_dut();
        lsbfirst = 1;
        mode = 2'b10;  // CPOL=1, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'hC3;
        expected_rx = 8'h3C;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with CPOL=1 test completed");
        
        // Test 7: MSB first with CPHA=1
        reset_dut();
        lsbfirst = 0;
        mode = 2'b01;  // CPOL=0, CPHA=1
        prescaller = 3'b001;
        expected_tx = 8'hAA;
        expected_rx = 8'h55;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with CPHA=1 test completed");
        
        // Test 8: LSB first with CPHA=1
        reset_dut();
        lsbfirst = 1;
        mode = 2'b11;  // CPOL=1, CPHA=1
        prescaller = 3'b001;
        expected_tx = 8'h55;
        expected_rx = 8'hAA;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with CPHA=1 test completed");
        
        // Test 9: MSB first with different prescaler
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b010;  // Different prescaler
        expected_tx = 8'hF0;
        expected_rx = 8'h0F;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with different prescaler test completed");
        
        // Test 10: LSB first with different prescaler
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b011;  // Different prescaler
        expected_tx = 8'h0F;
        expected_rx = 8'hF0;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with different prescaler test completed");
        
        // All tests passed
        $display("PASS: [REQ_07]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_07] Test timeout");
    end

endmodule

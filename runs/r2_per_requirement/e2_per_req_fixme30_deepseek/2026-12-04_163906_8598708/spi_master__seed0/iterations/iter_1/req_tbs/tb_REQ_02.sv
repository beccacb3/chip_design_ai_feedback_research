`timescale 1ns/1ps

module tb_REQ_02;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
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
    
    // Bidirectional data bus drive
    assign data = (wr) ? data_drive : 8'hZ;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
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
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to perform write operation
    task write_data(input [7:0] write_val, input [2:0] presc_val);
        begin
            @(posedge clk);
            #1;
            data_drive = write_val;
            prescaller = presc_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_drive = 8'h00;
        end
    endtask
    
    // Task to check buffer empty after write
    task check_write_when_empty(input [7:0] expected_data, input [2:0] expected_presc);
        begin
            // Check buffer empty flag toggled (should be 0 after write)
            if (buffempty !== 0) begin
                $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write when empty, got %b", buffempty);
            end
            
            // Check senderr not set
            if (senderr !== 0) begin
                $fatal(1, "FAIL: [REQ_02] senderr should be 0 after successful write, got %b", senderr);
            end
            
            // Wait for transmission to complete
            wait (buffempty === 1);
            #1;
            
            // Check charreceived was asserted
            if (charreceived !== 1) begin
                $fatal(1, "FAIL: [REQ_02] charreceived should be 1 after transmission, got %b", charreceived);
            end
            
            // Read back the data
            @(posedge clk);
            #1;
            rd = 1;
            @(posedge clk);
            #1;
            rd = 0;
            
            // Check received data matches expected
            if (data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_02] Data mismatch: expected %h, got %h", expected_data, data);
            end
            
            test_count = test_count + 1;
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
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write when empty with MSB first, mode 0
        write_data(8'hA5, 3'b001);
        check_write_when_empty(8'h00, 3'b001);
        
        // Test 2: Write when empty with different data and prescaler
        reset_dut();
        write_data(8'h5A, 3'b111);
        check_write_when_empty(8'h00, 3'b111);
        
        // Test 3: Write when empty with LSB first
        reset_dut();
        lsbfirst = 1;
        write_data(8'hFF, 3'b010);
        check_write_when_empty(8'h00, 3'b010);
        
        // Test 4: Write when empty with different SPI mode
        reset_dut();
        mode = 2'b11;
        write_data(8'h0F, 3'b100);
        check_write_when_empty(8'h00, 3'b100);
        
        // Test 5: Write when empty with mode 2
        reset_dut();
        mode = 2'b10;
        write_data(8'hF0, 3'b011);
        check_write_when_empty(8'h00, 3'b011);
        
        // Test 6: Write when empty with mode 1
        reset_dut();
        mode = 2'b01;
        write_data(8'h55, 3'b101);
        check_write_when_empty(8'h00, 3'b101);
        
        // Test 7: Write when empty with prescaler 0
        reset_dut();
        write_data(8'hAA, 3'b000);
        check_write_when_empty(8'h00, 3'b000);
        
        // Test 8: Write when empty with prescaler 7
        reset_dut();
        write_data(8'h33, 3'b111);
        check_write_when_empty(8'h00, 3'b111);
        
        // Test 9: Write when empty with all ones data
        reset_dut();
        write_data(8'hFF, 3'b001);
        check_write_when_empty(8'h00, 3'b001);
        
        // Test 10: Write when empty with all zeros data
        reset_dut();
        write_data(8'h00, 3'b010);
        check_write_when_empty(8'h00, 3'b010);
        
        // Test 11: Write when empty with alternating bits
        reset_dut();
        write_data(8'hAA, 3'b100);
        check_write_when_empty(8'h00, 3'b100);
        
        // Test 12: Write when empty with LSB first and mode 3
        reset_dut();
        lsbfirst = 1;
        mode = 2'b11;
        write_data(8'hC3, 3'b110);
        check_write_when_empty(8'h00, 3'b110);
        
        // Test 13: Write when empty with LSB first and mode 2
        reset_dut();
        lsbfirst = 1;
        mode = 2'b10;
        write_data(8'h3C, 3'b101);
        check_write_when_empty(8'h00, 3'b101);
        
        // Test 14: Write when empty with LSB first and mode 1
        reset_dut();
        lsbfirst = 1;
        mode = 2'b01;
        write_data(8'h96, 3'b011);
        check_write_when_empty(8'h00, 3'b011);
        
        // Test 15: Write when empty with LSB first and mode 0
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        write_data(8'h69, 3'b001);
        check_write_when_empty(8'h00, 3'b001);
        
        // Test 16: Write when empty with random data and prescaler
        reset_dut();
        write_data(8'h7E, 3'b110);
        check_write_when_empty(8'h00, 3'b110);
        
        // Test 17: Write when empty with random data and prescaler
        reset_dut();
        write_data(8'h81, 3'b010);
        check_write_when_empty(8'h00, 3'b010);
        
        // Test 18: Write when empty with random data and prescaler
        reset_dut();
        write_data(8'h42, 3'b100);
        check_write_when_empty(8'h00, 3'b100);
        
        // Test 19: Write when empty with random data and prescaler
        reset_dut();
        write_data(8'hBD, 3'b001);
        check_write_when_empty(8'h00, 3'b001);
        
        // Test 20: Write when empty with random data and prescaler
        reset_dut();
        write_data(8'h24, 3'b111);
        check_write_when_empty(8'h00, 3'b111);
        
        // All tests passed
        $display("PASS: [REQ_02]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_02] Testbench timeout");
    end

endmodule

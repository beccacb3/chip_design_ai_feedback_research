module tb_REQ_02;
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
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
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
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_enable = 0;
        data_drive = 8'h00;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to perform write operation
    task write_data(input [7:0] write_val, input [2:0] prescale_val);
        @(negedge clk);
        data_enable = 1;
        data_drive = write_val;
        prescaller = prescale_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_enable = 0;
        data_drive = 8'h00;
    endtask
    
    // Test procedure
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
        data_enable = 0;
        data_drive = 8'h00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write when buffer is empty
        // Verify initial state
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] Initial buffempty should be 1 after reset");
        end
        
        // Perform write operation
        write_data(8'hA5, 3'b101);
        
        // Check buffer-full flag toggled (buffempty should be 0)
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write to empty buffer");
        end
        
        // Wait for transmission to complete and buffer to empty again
        // The DUT will process the data and return to idle
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 2: Write different data with different prescaler
        write_data(8'h3C, 3'b010);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after second write to empty buffer");
        end
        
        // Wait for transmission to complete
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 3: Write with LSB first mode
        lsbfirst = 1;
        write_data(8'hF0, 3'b111);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 4: Write with different SPI modes
        lsbfirst = 0;
        mode = 2'b11;
        write_data(8'h0F, 3'b001);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 3");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 5: Write with mode 2
        mode = 2'b10;
        write_data(8'h55, 3'b100);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 2");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 6: Write with mode 1
        mode = 2'b01;
        write_data(8'hAA, 3'b011);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 1");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 7: Write with mode 0 (default)
        mode = 2'b00;
        write_data(8'hFF, 3'b110);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 0");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 8: Write with LSB first and mode 3
        lsbfirst = 1;
        mode = 2'b11;
        write_data(8'h01, 3'b000);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 3");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 9: Write with LSB first and mode 2
        mode = 2'b10;
        write_data(8'h80, 3'b001);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 2");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 10: Write with LSB first and mode 1
        mode = 2'b01;
        write_data(8'h7E, 3'b010);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 1");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 11: Write with LSB first and mode 0
        mode = 2'b00;
        write_data(8'h81, 3'b011);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 0");
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 12: Verify senderr is not set on successful write
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should be 0 after successful write");
        end
        
        // Test 13: Verify charreceived is set after transmission
        // Wait for a write and check charreceived
        write_data(8'h42, 3'b100);
        wait(charreceived === 1'b1);
        @(negedge clk);
        
        // Test 14: Verify data can be read back
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        // Test 15: Write with all ones data
        write_data(8'hFF, 3'b101);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with all ones");
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 16: Write with all zeros data
        write_data(8'h00, 3'b110);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with all zeros");
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 17: Write with alternating pattern
        write_data(8'hAA, 3'b111);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with alternating pattern");
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 18: Write with reverse alternating pattern
        write_data(8'h55, 3'b000);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with reverse alternating pattern");
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 19: Verify buffer empty after all operations
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_02] buffempty should be 1 after all transmissions complete");
        end
        
        // Test 20: Verify senderr remains 0
        if (senderr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_02] senderr should remain 0 for all successful writes");
        end
        
        $display("PASS: [REQ_02]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_02] Testbench timeout");
    end

endmodule

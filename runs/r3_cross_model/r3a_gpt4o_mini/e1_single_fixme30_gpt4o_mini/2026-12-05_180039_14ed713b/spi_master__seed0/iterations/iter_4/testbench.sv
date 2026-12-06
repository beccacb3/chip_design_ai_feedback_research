module tb_spi_master;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Wire for data
    reg [WORD_LEN-1:0] data_reg; // Register to hold data for writing
    reg wr;
    reg rd;
    reg [2:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    
    wire buffempty;
    wire sck;
    wire mosi;
    wire ss;
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
        .clk(clk),
        .rst(rst),
        .data(data), // Connect to the wire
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
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;
        data_reg = 8'b0; // Initialize data_reg to zero

        // Reset DUT
        #10 rst = 0;
        #10 rst = 1;

        // Test 1: Check buffer empty after reset
        if (!buffempty) 
            $fatal(1, "FAIL: Buffer should be empty after reset");

        // Test 2: Write data to the buffer
        test_write(8'hA5);
        // Check buffer empty flag
        if (!buffempty) 
            $fatal(1, "FAIL: Buffer should be empty after write");

        // Test 3: Read data from the buffer
        test_read(8'hA5);
        
        // Test 4: Check send error when writing to a full buffer
        test_write(8'hFF);
        test_write(8'hFF); // Attempt to write again
        if (!senderr) 
            $fatal(1, "FAIL: Expected send error when writing to full buffer");

        // Reset send error
        res_senderr = 1;
        #10 res_senderr = 0;

        // Test 5: Change SPI mode and write data
        mode = 2'b01; // Change mode
        test_write(8'h5A);
        test_read(8'h5A);

        // Test 6: Change bit order and write data
        lsbfirst = 1; // LSB first
        test_write(8'h3C);
        test_read(8'h3C);

        // Test 7: Check buffer empty after read
        if (!buffempty) 
            $fatal(1, "FAIL: Buffer should be empty after read");

        // Test 8: Check character received flag
        if (!charreceived) 
            $fatal(1, "FAIL: Character received flag should be set after read");

        // Test 9: Check reset behavior
        rst = 1;
        #10 rst = 0;
        if (buffempty) 
            $fatal(1, "FAIL: Buffer should be empty after reset");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to write data
    task test_write(input [WORD_LEN-1:0] write_data);
        begin
            // Drive data only when writing
            wr = 1;
            data_reg = write_data; // Assign data for writing
            #10; // Wait for processing
            wr = 0; // Hold write for one clock cycle
            #10; // Wait for processing
            data_reg = 8'b0; // Reset data_reg after write
        end
    endtask

    // Task to read data
    task test_read(input [WORD_LEN-1:0] expected_data);
        begin
            rd = 1;
            #10; // Wait for processing
            rd = 0; // Hold read for one clock cycle
            #10; // Wait for processing
            if (data !== expected_data) 
                $fatal(1, "FAIL: Read data mismatch, expected %h, got %h", expected_data, data);
        end
    endtask

endmodule

module tb_REQ_13;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE-1:0] prescaller;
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
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test case 1: char_pending
        test_char_pending();

        // Test case 2: no_char_pending
        test_no_char_pending();

        // If all tests pass
        $display("PASS: [REQ_13]");
        $finish;
    end

    // Task to test char_pending scenario
    task test_char_pending;
        begin
            // Initialize signals
            prescaller = 3'b000; // Prescaler value
            lsbfirst = 1'b0; // MSB first
            mode = 2'b00; // SPI mode 0
            res_senderr = 1'b0; // No reset for send error
            wr = 1'b1; // Enable write
            rd = 1'b0; // Disable read
            miso = 1'b0; // Initialize miso

            // Write data to the buffer
            #10;
            data = 8'hAA; // Data to send
            #10;
            wr = 1'b0; // Disable write

            // Simulate receiving a character
            miso = 1'b1; // Simulate slave sending data
            #10; // Wait for DUT to process

            // Check if charreceived output is high
            if (dut.charreceived !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_13] charreceived should be high when a character is pending.");
            end

            // Reset charreceived to simulate processing
            #10; // Allow time for processing
            miso = 1'b0; // No more data
            #10; // Wait for DUT to process
        end
    endtask

    // Task to test no_char_pending scenario
    task test_no_char_pending;
        begin
            // Initialize signals
            prescaller = 3'b000; // Prescaler value
            lsbfirst = 1'b0; // MSB first
            mode = 2'b00; // SPI mode 0
            res_senderr = 1'b0; // No reset for send error
            wr = 1'b0; // Disable write
            rd = 1'b1; // Enable read

            // Simulate no character received
            #10; // Wait for DUT to process
            // Ensure charreceived is low
            if (dut.charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_13] charreceived should be low when no character is pending.");
            end
        end
    endtask

endmodule

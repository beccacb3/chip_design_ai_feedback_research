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
        forever #5 clk = ~clk; // 10 time units clock period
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

        // End simulation
        $display("PASS: [REQ_13]");
        $finish;
    end

    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            #10;
            rst = 0;
            #10;
        end
    endtask

    // Task to test char_pending scenario
    task test_char_pending();
        // Reset DUT before test
        reset_dut();

        // Initialize inputs
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1'b0; // MSB first
        mode = 2'b00; // SPI mode 0
        res_senderr = 1'b0; // No reset for send error
        wr = 1'b1; // Enable write
        miso = 1'b0; // Initialize miso

        // Write data to the buffer
        #10;
        data = 8'hAA; // Data to send
        wr = 1'b0; // Disable write

        // Simulate receiving a character
        #10;
        miso = 1'b1; // Simulated data from slave
        rd = 1'b1; // Enable read

        // Wait for character received signal to be asserted
        #10;
        rd = 1'b0; // Disable read

        // Check if charreceived is asserted
        if (!charreceived) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should be asserted for char_pending");
        end

        // Check if buffempty is still low
        if (buffempty) begin
            $fatal(1, "FAIL: [REQ_13] buffempty should be low for char_pending");
        end
    endtask

    // Task to test no_char_pending scenario
    task test_no_char_pending();
        // Reset DUT before test
        reset_dut();

        // Initialize inputs
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1'b0; // MSB first
        mode = 2'b00; // SPI mode 0
        res_senderr = 1'b0; // No reset for send error
        wr = 1'b0; // Disable write
        rd = 1'b0; // Disable read
        miso = 1'b0; // No data from slave

        // Wait for some time to ensure no character is received
        #20;

        // Check if charreceived is not asserted
        if (charreceived) begin
            $fatal(1, "FAIL: [REQ_13] charreceived should not be asserted for no_char_pending");
        end

        // Check if buffempty is asserted
        if (!buffempty) begin
            $fatal(1, "FAIL: [REQ_13] buffempty should be asserted for no_char_pending");
        end
    endtask

endmodule

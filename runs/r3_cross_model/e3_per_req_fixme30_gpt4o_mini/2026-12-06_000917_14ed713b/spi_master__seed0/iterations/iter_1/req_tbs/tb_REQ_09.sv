module tb_REQ_09;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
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

        // Test scenarios
        test_char_received_toggle();
        test_completion_with_unread_character();
        test_read_clears_char();

        // If all tests pass
        $display("PASS: [REQ_09]");
        $finish;
    end

    // Task to test character received toggle
    task test_char_received_toggle();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1'b0; // MSB first
        mode = 2'b00; // SPI mode 0
        reg [WORD_LEN-1:0] temp_data = 8'hA5; // Test data
        wr = 1;
        rd = 0;
        res_senderr = 0;

        // Write data to the DUT
        #10;
        wr = 0; // Clear write signal

        // Wait for character to be received
        wait(charreceived);
        if (!charreceived) begin
            $fatal(1, "FAIL: [REQ_09] char_received_toggle failed to toggle.");
        end

        // Check if senderr is low
        if (senderr) begin
            $fatal(1, "FAIL: [REQ_09] Unexpected send error after character received.");
        end
    endtask

    // Task to test completion with unread character
    task test_completion_with_unread_character();
        // Setup
        reg [WORD_LEN-1:0] temp_data = 8'h5A; // New test data
        wr = 1;
        #10;
        wr = 0; // Clear write signal

        // Wait for character to be received
        wait(charreceived);
        if (!charreceived) begin
            $fatal(1, "FAIL: [REQ_09] char_received_toggle failed to toggle.");
        end

        // Attempt to write again without reading
        wr = 1;
        #10;
        wr = 0; // Clear write signal

        // Check if senderr is high
        if (!senderr) begin
            $fatal(1, "FAIL: [REQ_09] Expected send error when writing with unread character.");
        end
    endtask

    // Task to test read clears char
    task test_read_clears_char();
        // Setup
        rd = 1; // Start read
        #10;
        rd = 0; // Clear read signal

        // Wait for character to be acknowledged
        #10; // Wait for a clock cycle to ensure state settles
        if (charreceived) begin
            $fatal(1, "FAIL: [REQ_09] char_received should not be set after read.");
        end

        // Check if buffer is empty
        if (!buffempty) begin
            $fatal(1, "FAIL: [REQ_09] Buffer should be empty after read.");
        end
    endtask

endmodule

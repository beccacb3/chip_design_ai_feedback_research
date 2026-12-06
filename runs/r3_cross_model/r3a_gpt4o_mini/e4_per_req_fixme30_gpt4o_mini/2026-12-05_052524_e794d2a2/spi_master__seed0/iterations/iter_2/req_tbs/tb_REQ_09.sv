module tb_REQ_09;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Change to reg for driving inout compatibility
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

        // Release reset
        #10 rst = 0;

        // Test case 1: char_received_toggle
        test_char_received_toggle();

        // Test case 2: completion_with_unread_character
        test_completion_with_unread_character();

        // Test case 3: read_clears_char
        test_read_clears_char();

        // End simulation
        $display("PASS: [REQ_09]");
        $finish;
    end

    // Task to test character received toggle
    task test_char_received_toggle();
        reg [WORD_LEN-1:0] temp_data;
        temp_data = 8'hA5; // Example data
        wr = 1;
        data = temp_data; // Drive data
        #10 wr = 0; // Trigger write

        // Wait for character to be received
        wait(charreceived);
        if (!charreceived) begin
            $fatal(1, "FAIL: [REQ_09] char_received_toggle failed to toggle.");
        end
    endtask

    // Task to test completion with unread character
    task test_completion_with_unread_character();
        reg [WORD_LEN-1:0] temp_data;
        temp_data = 8'h5A; // Example data
        wr = 1;
        data = temp_data; // Drive data
        #10 wr = 0; // Trigger write

        // Wait for character to be received
        wait(charreceived);
        if (!charreceived) begin
            $fatal(1, "FAIL: [REQ_09] completion_with_unread_character failed to toggle.");
        end

        // Attempt to write again without reading
        temp_data = 8'hFF; // New data
        wr = 1;
        data = temp_data; // Drive new data
        #10 wr = 0; // Trigger write

        // Check for send error
        if (!senderr) begin
            $fatal(1, "FAIL: [REQ_09] senderr should be set when writing with unread character.");
        end
    endtask

    // Task to test read clears char
    task test_read_clears_char();
        rd = 1;
        #10 rd = 0; // Trigger read

        // Check if charreceived is cleared
        if (charreceived) begin
            $fatal(1, "FAIL: [REQ_09] read_clears_char failed to clear charreceived.");
        end
    endtask

endmodule

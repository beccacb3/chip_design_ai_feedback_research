module tb_REQ_13;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Change to reg for assignment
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
    wire charreceived;
    wire senderr;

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
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;
        data = 0; // Initialize data

        // Release reset
        #10 rst = 0;

        // Test case 1: char_pending
        test_char_pending();

        // Test case 2: no_char_pending
        test_no_char_pending();

        // End simulation
        $display("PASS: [REQ_13]");
        $finish;
    end

    // Task to test char_pending scenario
    task test_char_pending;
        begin
            // Simulate writing data
            data = 8'hAA; // Example data
            wr = 1;
            #10 wr = 0; // Release write signal

            // Wait for character to be received
            wait(charreceived);
            #10; // Wait for one clock cycle

            // Check if charreceived is high
            if (!charreceived) begin
                $fatal(1, "FAIL: [REQ_13] char_pending: charreceived should be high.");
            end

            // Check if senderr is low
            if (senderr) begin
                $fatal(1, "FAIL: [REQ_13] char_pending: senderr should be low.");
            end
        end
    endtask

    // Task to test no_char_pending scenario
    task test_no_char_pending;
        begin
            // Reset charreceived
            res_senderr = 1;
            #10 res_senderr = 0;

            // Wait for a clock cycle to ensure DUT processes the reset
            #10;

            // Check if charreceived is low
            if (charreceived) begin
                $fatal(1, "FAIL: [REQ_13] no_char_pending: charreceived should be low.");
            end

            // Check if senderr is low
            if (senderr) begin
                $fatal(1, "FAIL: [REQ_13] no_char_pending: senderr should be low.");
            end
        end
    endtask

endmodule

module tb_REQ_03;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Change to reg for inout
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
    wire ss; // Keep as wire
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
        miso = 0; // Initialize miso
        data = 8'h00; // Initialize data

        // Reset DUT
        #10 rst = 0;
        #10 rst = 1;

        // Test: Attempt to write when buffer is not empty
        test_write_when_full();

        // Test: Clear error
        test_clear_error();

        // Test: Reset clears error
        test_reset_clear_error();

        // End of tests
        $display("PASS: [REQ_03]");
        $finish;
    end

    // Task to test writing when buffer is full
    task test_write_when_full;
        begin
            // Write data to the buffer
            data = 8'hAA; // Set data to write
            wr = 1;
            #10 wr = 0; // Release write signal

            // Wait for the buffer to be full
            wait(!buffempty);

            // Attempt to write again
            wr = 1;
            #10 wr = 0; // Release write signal

            // Check for send error
            if (!senderr) begin
                $fatal(1, "FAIL: [REQ_03] Expected senderr to be asserted when writing to a full buffer.");
            end
        end
    endtask

    // Task to test clearing the send error
    task test_clear_error;
        begin
            // Clear the send error
            res_senderr = 1;
            #10 res_senderr = 0;

            // Check that send error is cleared
            if (senderr) begin
                $fatal(1, "FAIL: [REQ_03] Expected senderr to be cleared after res_senderr is asserted.");
            end
        end
    endtask

    // Task to test reset clears the send error
    task test_reset_clear_error;
        begin
            // Write data to the buffer
            data = 8'hAA; // Set data to write
            wr = 1;
            #10 wr = 0; // Release write signal

            // Wait for the buffer to be full
            wait(!buffempty);

            // Attempt to write again
            wr = 1;
            #10 wr = 0; // Release write signal

            // Check for send error
            if (!senderr) begin
                $fatal(1, "FAIL: [REQ_03] Expected senderr to be asserted when writing to a full buffer.");
            end

            // Reset DUT
            rst = 0;
            #10 rst = 1;

            // Check that send error is cleared after reset
            if (senderr) begin
                $fatal(1, "FAIL: [REQ_03] Expected senderr to be cleared after reset.");
            end
        end
    endtask

endmodule

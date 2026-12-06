module tb_REQ_10;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    reg wr;
    reg rd;
    reg [WORD_LEN-1:0] data;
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
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        data = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;

        // Release reset
        #10 rst = 0;

        // Test read active
        test_read_active();

        // Test read inactive
        test_read_inactive();

        // End simulation
        $display("PASS: [REQ_10]");
        $finish;
    end

    // Task to test read active condition
    task test_read_active;
        begin
            // Write data to the DUT
            wr = 1;
            data = 8'hAA; // Example data
            prescaller = 3'b001; // Set prescaler
            #10 wr = 0; // Release write

            // Wait for character received
            wait(charreceived);
            // Assert read
            rd = 1;
            #10; // Wait for a clock cycle
            if (data !== mosi) begin
                $fatal(1, "FAIL: [REQ_10] Read data mismatch during active read.");
            end
            rd = 0; // Release read
        end
    endtask

    // Task to test read inactive condition
    task test_read_inactive;
        begin
            // Ensure the buffer is empty
            if (!buffempty) begin
                $fatal(1, "FAIL: [REQ_10] Buffer should be empty before read inactive test.");
            end

            // Assert read while buffer is empty
            rd = 1;
            #10; // Wait for a clock cycle
            if (dut.data !== 8'bz) begin
                $fatal(1, "FAIL: [REQ_10] Data should be high-impedance when read is asserted and buffer is empty.");
            end
            rd = 0; // Release read
        end
    endtask

    // Tri-state buffer for data output
    assign data = (rd && !buffempty) ? mosi : 8'bz;

endmodule

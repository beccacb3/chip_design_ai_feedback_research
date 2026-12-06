module tb_REQ_10;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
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
    wire senderr;
    wire charreceived;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility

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

        // Release reset
        #10 rst = 0;

        // Test read inactive state
        test_read_inactive();

        // Test read active state
        test_read_active();

        // Final check
        $display("PASS: [REQ_10]");
        $finish;
    end

    // Task to test read inactive state
    task test_read_inactive;
        begin
            // Ensure data is high-impedance when read is not asserted
            rd = 0;
            #10; // Wait for a clock cycle
            if (data !== 8'bz) begin
                $fatal(1, "FAIL: [REQ_10] Data should be high-impedance when read is inactive.");
            end
        end
    endtask

    // Task to test read active state
    task test_read_active;
        begin
            // Prepare data for writing
            wr = 1; // Write enable
            #10; // Wait for a clock cycle
            // Drive data to DUT
            dut.data = 8'hAA; // Example data
            wr = 0; // Disable write

            // Assert read
            rd = 1;
            #10; // Wait for a clock cycle to allow DUT to drive data
            if (data !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_10] Data read does not match expected value.");
            end
            rd = 0; // Deassert read
        end
    endtask

endmodule

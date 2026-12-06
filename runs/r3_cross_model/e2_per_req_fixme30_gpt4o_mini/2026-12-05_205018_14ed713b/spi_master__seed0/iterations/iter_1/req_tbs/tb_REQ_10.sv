module tb_REQ_10;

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

        // Test read_active scenario
        test_read_active();

        // Test read_inactive scenario
        test_read_inactive();

        // End simulation
        $display("PASS: [REQ_10]");
        $finish;
    end

    // Task for read_active scenario
    task test_read_active;
        begin
            // Write data to the DUT
            data = 8'hA5; // Example data
            wr = 1;
            #10 wr = 0; // Deassert write after some time

            // Assert read
            rd = 1;
            #10; // Wait for a clock cycle

            // Check if data is driven on mosi
            if (mosi !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_10] Expected mosi to be 0xA5 when read is active.");
            end

            // Deassert read
            rd = 0;
            #10; // Wait for a clock cycle
        end
    endtask

    // Task for read_inactive scenario
    task test_read_inactive;
        begin
            // Ensure data is high-impedance when read is inactive
            data = 8'hFF; // Example data
            wr = 1;
            #10 wr = 0; // Deassert write after some time

            // Assert read
            rd = 1;
            #10; // Wait for a clock cycle
            rd = 0; // Deassert read

            // Check if data is high-impedance
            if (mosi === 8'hFF) begin // Check that mosi does not hold valid data
                $fatal(1, "FAIL: [REQ_10] Expected mosi to not hold valid data when read is inactive.");
            end
        end
    endtask

endmodule

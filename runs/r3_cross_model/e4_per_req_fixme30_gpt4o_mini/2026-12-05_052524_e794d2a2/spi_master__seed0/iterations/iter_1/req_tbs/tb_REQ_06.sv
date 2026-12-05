module tb_REQ_06;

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

        // Test counting prescaler
        test_counting_prescaler();

        // Test prescaler reached
        test_prescaler_reached();

        // End simulation
        $display("PASS: [REQ_06]");
        $finish;
    end

    // Task to test counting prescaler
    task test_counting_prescaler;
        integer i;
        begin
            // Set prescaler to a non-zero value
            prescaller = 3'b010; // Prescaler value of 2
            wr = 1; // Trigger write
            data = 8'hAA; // Sample data
            #10 wr = 0; // Release write

            // Wait for the DUT to enter busy state
            wait(dut.ss == 0); // Assuming ss is low when busy

            // Check prescaler counting
            for (i = 0; i < 4; i++) begin
                #10; // Wait for clock cycles
                if (dut.prescaller_cnt !== i) begin
                    $fatal(1, "FAIL: [REQ_06] prescaler count mismatch at cycle %0d: expected %0d, got %0d", i, dut.prescaller_cnt);
                end
            end
        end
    endtask

    // Task to test prescaler reached
    task test_prescaler_reached;
        begin
            // Wait until prescaler reaches the demultiplexed value
            wait(dut.prescaller_cnt == dut.prescdemux);

            // Check if SPI clock counter increments after prescaler reaches
            #10; // Wait for clock cycle
            if (dut.sck !== 1) begin
                $fatal(1, "FAIL: [REQ_06] SPI clock did not increment after prescaler reached");
            end
        end
    endtask

endmodule

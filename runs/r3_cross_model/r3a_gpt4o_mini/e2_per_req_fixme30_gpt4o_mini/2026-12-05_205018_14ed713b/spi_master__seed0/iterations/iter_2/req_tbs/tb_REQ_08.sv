module tb_REQ_08;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler
    localparam CLK_PERIOD = 10; // Clock period for simulation

    // DUT Signals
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
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #CLK_PERIOD;
        rst = 0;

        // Test scenarios
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();

        $display("PASS: [REQ_08]");
        $finish;
    end

    // Task to test MSB MOSI phase
    task test_msb_mosi_phase();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        wr = 1; // Trigger write
        data = 8'b10101010; // Data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for busy state
        wait(charreceived); // Wait for character received

        // Check MOSI output during clock phases
        check_mosi_output(1'b1); // First bit
        check_mosi_output(1'b0); // Second bit
        check_mosi_output(1'b1); // Third bit
        check_mosi_output(1'b0); // Fourth bit
        check_mosi_output(1'b1); // Fifth bit
        check_mosi_output(1'b0); // Sixth bit
        check_mosi_output(1'b1); // Seventh bit
        check_mosi_output(1'b0); // Eighth bit

        // Check if character received
        if (!charreceived) 
            $fatal(1, "FAIL: [REQ_08] Character not received after MSB transmission");
    endtask

    // Task to test LSB MOSI phase
    task test_lsb_mosi_phase();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        wr = 1; // Trigger write
        data = 8'b10101010; // Data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for busy state
        wait(charreceived); // Wait for character received

        // Check MOSI output during clock phases
        check_mosi_output(1'b0); // First bit
        check_mosi_output(1'b1); // Second bit
        check_mosi_output(1'b0); // Third bit
        check_mosi_output(1'b1); // Fourth bit
        check_mosi_output(1'b0); // Fifth bit
        check_mosi_output(1'b1); // Sixth bit
        check_mosi_output(1'b0); // Seventh bit
        check_mosi_output(1'b1); // Eighth bit

        // Check if character received
        if (!charreceived) 
            $fatal(1, "FAIL: [REQ_08] Character not received after LSB transmission");
    endtask

    // Task to test word complete
    task test_word_complete();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        wr = 1; // Trigger write
        data = 8'b11001100; // Data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for busy state
        wait(charreceived); // Wait for character received

        // Wait for completion
        wait(ss == 1'b1); // Check if slave select is deasserted

        // Check if slave select is deasserted
        if (ss !== 1'b1) 
            $fatal(1, "FAIL: [REQ_08] Slave select not deasserted after word complete");
    endtask

    // Task to test word complete with no more data
    task test_word_complete_no_more_data();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        wr = 1; // Trigger write
        data = 8'b11110000; // Data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for busy state
        wait(charreceived); // Wait for character received

        // Wait for completion
        wait(ss == 1'b1); // Check if slave select is deasserted

        // Check if slave select is deasserted
        if (ss !== 1'b1) 
            $fatal(1, "FAIL: [REQ_08] Slave select not deasserted after word complete with no more data");
    endtask

    // Task to test word complete with queued data
    task test_word_complete_queued_data();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        wr = 1; // Trigger write
        data = 8'b10101010; // Data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for busy state
        wait(charreceived); // Wait for character received

        // Queue another data
        wr = 1; // Trigger write
        data = 8'b01010101; // New data to send
        #CLK_PERIOD;
        wr = 0; // Release write

        // Wait for completion
        wait(ss == 1'b1); // Check if slave select is deasserted

        // Check if slave select is deasserted
        if (ss !== 1'b1) 
            $fatal(1, "FAIL: [REQ_08] Slave select not deasserted after word complete with queued data");
    endtask

    // Task to check MOSI output
    task check_mosi_output(input bit expected);
        // Wait for the next clock edge
        @(posedge clk);
        if (mosi !== expected) 
            $fatal(1, "FAIL: [REQ_08] MOSI output mismatch, expected %b, got %b", expected, mosi);
    endtask

endmodule

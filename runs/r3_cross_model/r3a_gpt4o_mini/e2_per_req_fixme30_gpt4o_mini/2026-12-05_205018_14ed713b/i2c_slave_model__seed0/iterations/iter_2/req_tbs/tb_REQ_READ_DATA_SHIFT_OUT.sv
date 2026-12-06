module tb_REQ_READ_DATA_SHIFT_OUT;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // Change to wire for inout compatibility
    reg [7:0] mem [0:MEM_SIZE-1]; // Internal memory for the DUT
    reg [7:0] expected_data;
    integer i;

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    reg sda_out; // Internal register to control SDA
    assign sda = (sda_out) ? 1'b0 : 1'bz; // Tri-state control for SDA

    // Task to perform start condition
    task start_condition();
        @(posedge scl);
        sda_out = 0; // Start condition
        @(posedge scl);
        sda_out = 1; // Release SDA
    endtask

    // Task to perform stop condition
    task stop_condition();
        @(posedge scl);
        sda_out = 0; // Start stop condition
        @(posedge scl);
        sda_out = 1; // Stop condition
    endtask

    // Task to send address
    task send_address(input [6:0] address);
        integer j;
        for (j = 0; j < 7; j++) begin
            @(posedge scl);
            sda_out = address[6 - j]; // Send address
        end
        @(posedge scl);
        sda_out = 1; // R/W bit (1 for read)
        @(posedge scl);
    endtask

    // Task to read data
    task read_data();
        for (i = 0; i < MEM_SIZE; i++) begin
            @(posedge scl);
            expected_data = mem[i]; // Expected data from memory
            if (sda !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch at address %0d. Expected: %0h, Got: %0h", i, expected_data, sda);
            end
            @(posedge scl);
            // Acknowledge after data
            @(posedge scl);
            sda_out = 0; // Acknowledge
            @(posedge scl);
            sda_out = 1; // Release SDA
        end
    endtask

    // Test Procedure
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3

        // Start Condition
        start_condition();

        // Send Address with Read Bit
        send_address(I2C_ADR);

        // Acknowledge Address
        @(posedge scl);
        sda_out = 0; // Acknowledge
        @(posedge scl);
        sda_out = 1; // Release SDA

        // Read Data
        read_data();

        // Stop Condition
        stop_condition();

        // Final Check
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

endmodule

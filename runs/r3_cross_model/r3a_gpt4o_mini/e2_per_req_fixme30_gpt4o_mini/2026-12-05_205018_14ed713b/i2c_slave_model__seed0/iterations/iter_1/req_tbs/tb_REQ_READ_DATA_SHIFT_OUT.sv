module tb_REQ_READ_DATA_SHIFT_OUT;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // Change to wire for inout compatibility
    reg [7:0] mem [0:MEM_SIZE-1]; // Internal memory for the DUT
    reg [7:0] expected_data;
    reg [2:0] state;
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
    assign sda = (sda_out) ? 1'bz : 1'b0; // Tri-state control for SDA

    // Test Procedure
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3

        // Start Condition
        @(posedge scl);
        sda_out = 0; // Start condition
        @(posedge scl);
        sda_out = 1; // Release SDA

        // Send Address with Read Bit
        @(posedge scl);
        for (i = 0; i < 8; i++) begin
            sda_out = I2C_ADR[i]; // Send address
            @(posedge scl);
        end
        sda_out = 1; // R/W bit (1 for read)
        @(posedge scl);

        // Acknowledge Address
        @(posedge scl);
        sda_out = 0; // Acknowledge
        @(posedge scl);
        sda_out = 1; // Release SDA

        // Read Data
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

        // Stop Condition
        @(posedge scl);
        sda_out = 0; // Start stop condition
        @(posedge scl);
        sda_out = 1; // Stop condition

        // Final Check
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

endmodule
